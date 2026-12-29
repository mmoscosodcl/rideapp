import * as admin from "firebase-admin";
import { setGlobalOptions } from "firebase-functions/v2";
import {
  onDocumentCreated,
  onDocumentWritten,
} from "firebase-functions/v2/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";
import {
  classifyAuditOperation,
  RawScoreLocation,
  sanitizePublicLocation,
  shouldSyncPublicScore,
} from "./logic";

admin.initializeApp();

const db = admin.firestore();
const messaging = admin.messaging();
const REGION = "us-central1";

setGlobalOptions({ region: REGION, maxInstances: 10 });

async function persistInboxNotification(params: {
  uid: string;
  title: string;
  body: string;
  type: string;
  workspaceId?: string;
  deepLinkRoute?: string;
}): Promise<void> {
  const ref = db
    .collection("users")
    .doc(params.uid)
    .collection("notifications")
    .doc();
  await ref.set({
    id: ref.id,
    uid: params.uid,
    title: params.title,
    body: params.body,
    type: params.type,
    workspaceId: params.workspaceId ?? null,
    deepLinkRoute: params.deepLinkRoute ?? null,
    isRead: false,
    receivedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

// 1. Sanitized Public Score Synchronization (Blueprint Section 7)
export const syncPublicScore = onDocumentWritten(
  { document: "workspaces/{wsId}/scores/{scoreId}", region: REGION },
  async (event) => {
    const { wsId, scoreId } = event.params;
    const after = (event.data?.after?.data() as Record<string, unknown>) || null;
    const publicRef = db.collection("public_scores").doc(scoreId);

    if (!shouldSyncPublicScore(after)) {
      await publicRef.delete().catch(() => undefined);
      return;
    }

    const sanitizedLocation = sanitizePublicLocation(
      after?.location as RawScoreLocation | undefined
    );
    const createdBy = String(after?.createdBy || "");
    let authorName = String(after?.authorDisplayName || "Rider");
    if (createdBy) {
      const userDoc = await db.collection("users").doc(createdBy).get();
      const profileName = userDoc.data()?.displayName;
      if (typeof profileName === "string" && profileName.trim().length > 0) {
        authorName = profileName.trim();
      }
    }

    await publicRef.set({
      scoreId,
      workspaceId: wsId,
      title: after?.title || "",
      categoryId: after?.categoryId || "place",
      categoryLabel: after?.categoryLabel || "Place",
      categoryIcon: after?.categoryIcon || "place",
      scoringMode: after?.scoringMode || "rubric",
      likertValue:
        typeof after?.likertValue === "number" ? after.likertValue : null,
      isLiked: typeof after?.isLiked === "boolean" ? after.isLiked : null,
      overallScore: after?.overallScore || 5.0,
      photoUrl: after?.photoWatermarkedUrl || after?.photoCleanUrl || "",
      ratings: after?.ratings || {},
      weights: after?.weights || {},
      review: after?.review || null,
      location: sanitizedLocation,
      authorDisplayName: authorName,
      publishedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
);

// 2. Append-Only Immutable Audit Trail (Blueprint Section 7)
export const auditWorkspaceChanges = onDocumentWritten(
  { document: "workspaces/{wsId}/{subcollection}/{docId}", region: REGION },
  async (event) => {
    const { wsId, subcollection, docId } = event.params;
    if (subcollection === "audit_logs" || subcollection === "invites") return;

    const before =
      (event.data?.before?.data() as Record<string, unknown>) || null;
    const after =
      (event.data?.after?.data() as Record<string, unknown>) || null;
    const operation = classifyAuditOperation(before, after);
    if (!operation) return;

    const actor = String(
      after?.deletedBy || after?.updatedBy || after?.createdBy || "system"
    );

    await db
      .collection("workspaces")
      .doc(wsId)
      .collection("audit_logs")
      .add({
        workspaceId: wsId,
        entityCollection: subcollection,
        entityId: docId,
        operation,
        performedBy: actor,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        beforeState: before,
        afterState: after,
      });
  }
);

// 3. Atomic Follower / Following Counter Maintenance (Blueprint Section 7)
export const onFollowingWrite = onDocumentWritten(
  { document: "users/{uid}/following/{targetUid}", region: REGION },
  async (event) => {
    const { uid, targetUid } = event.params;
    const existsBefore = Boolean(event.data?.before?.exists);
    const existsAfter = Boolean(event.data?.after?.exists);

    if (!existsBefore && existsAfter) {
      await Promise.all([
        db
          .collection("users")
          .doc(uid)
          .update({ followingCount: admin.firestore.FieldValue.increment(1) }),
        db
          .collection("users")
          .doc(targetUid)
          .update({ followersCount: admin.firestore.FieldValue.increment(1) }),
      ]);
    } else if (existsBefore && !existsAfter) {
      await Promise.all([
        db
          .collection("users")
          .doc(uid)
          .update({ followingCount: admin.firestore.FieldValue.increment(-1) }),
        db
          .collection("users")
          .doc(targetUid)
          .update({ followersCount: admin.firestore.FieldValue.increment(-1) }),
      ]);
    }
  }
);

// 4. Scheduled Note Reminders (Blueprint Section 7)
export const dispatchNoteReminders = onSchedule(
  { schedule: "every 5 minutes", region: REGION },
  async () => {
    const now = admin.firestore.Timestamp.now();
    const snap = await db
      .collectionGroup("notes")
      .where("isDeleted", "==", false)
      .where("reminderSentAt", "==", null)
      .where("reminderAt", "<=", now)
      .limit(100)
      .get();

    for (const doc of snap.docs) {
      const note = doc.data();
      const createdBy = String(note.createdBy || "");
      if (!createdBy) continue;

      const title = "Note Reminder";
      const body = String(note.title || "Check your scheduled note");
      const route = `/workspaces/${note.workspaceId}/notes/${doc.id}`;

      await persistInboxNotification({
        uid: createdBy,
        title,
        body,
        type: "NOTE_REMINDER",
        workspaceId: String(note.workspaceId || ""),
        deepLinkRoute: route,
      });

      const user = await db.collection("users").doc(createdBy).get();
      const tokens: string[] = Array.isArray(user.data()?.fcmTokens)
        ? user.data()?.fcmTokens
        : [];
      if (tokens.length > 0) {
        await messaging.sendEachForMulticast({
          tokens,
          notification: { title, body },
          data: {
            type: "NOTE_REMINDER",
            noteId: doc.id,
            workspaceId: String(note.workspaceId || ""),
          },
        });
      }
      await doc.ref.update({ reminderSentAt: now });
    }
  }
);

// 5. Workspace Invite Notification (Blueprint Section 7)
export const onWorkspaceInviteCreated = onDocumentCreated(
  { document: "workspaces/{wsId}/invites/{inviteId}", region: REGION },
  async (event) => {
    const invite = event.data?.data();
    if (!invite?.email) return;

    const userSnap = await db
      .collection("users")
      .where("email", "==", invite.email)
      .limit(1)
      .get();
    if (userSnap.empty) return;

    const targetUid = userSnap.docs[0].id;
    const title = "Workspace Invitation";
    const body = `You've been invited to join a workspace as ${invite.role}.`;
    const route = `/workspaces/${event.params.wsId}/join?inviteId=${event.params.inviteId}&token=${invite.token || ""}`;

    await persistInboxNotification({
      uid: targetUid,
      title,
      body,
      type: "WORKSPACE_INVITE",
      workspaceId: event.params.wsId,
      deepLinkRoute: route,
    });

    const tokens: string[] = Array.isArray(userSnap.docs[0].data().fcmTokens)
      ? userSnap.docs[0].data().fcmTokens
      : [];
    if (tokens.length > 0) {
      await messaging.sendEachForMulticast({
        tokens,
        notification: { title, body },
        data: {
          type: "WORKSPACE_INVITE",
          workspaceId: event.params.wsId,
          inviteId: event.params.inviteId,
        },
      });
    }
  }
);

// 6. Settlement Receipt Notification (Blueprint Section 7)
export const onSettlementCreated = onDocumentCreated(
  { document: "workspaces/{wsId}/settlements/{settlementId}", region: REGION },
  async (event) => {
    const settlement = event.data?.data();
    if (!settlement?.payeeUid) return;

    const payeeUid = String(settlement.payeeUid);
    const title = "Payment Received";
    const body = `A settlement of ${settlement.currency} ${settlement.amount} was recorded.`;

    await persistInboxNotification({
      uid: payeeUid,
      title,
      body,
      type: "SETTLEMENT_RECORDED",
      workspaceId: event.params.wsId,
      deepLinkRoute: "/budgets",
    });

    const payeeDoc = await db.collection("users").doc(payeeUid).get();
    const tokens: string[] = Array.isArray(payeeDoc.data()?.fcmTokens)
      ? payeeDoc.data()?.fcmTokens
      : [];
    if (tokens.length > 0) {
      await messaging.sendEachForMulticast({
        tokens,
        notification: { title, body },
        data: {
          type: "SETTLEMENT_RECORDED",
          workspaceId: event.params.wsId,
          settlementId: event.params.settlementId,
        },
      });
    }
  }
);

// 7. New Follower Push & Attention Center Notification (Blueprint Section 7)
export const onNewFollowerNotification = onDocumentCreated(
  { document: "users/{uid}/followers/{followerUid}", region: REGION },
  async (event) => {
    const { uid, followerUid } = event.params;
    const [target, follower] = await Promise.all([
      db.collection("users").doc(uid).get(),
      db.collection("users").doc(followerUid).get(),
    ]);

    const followerName = follower.data()?.displayName || "Someone";
    const title = "New Follower";
    const body = `${followerName} started following you.`;

    await persistInboxNotification({
      uid,
      title,
      body,
      type: "NEW_FOLLOWER",
      deepLinkRoute: "/community",
    });

    const tokens: string[] = Array.isArray(target.data()?.fcmTokens)
      ? target.data()?.fcmTokens
      : [];
    if (tokens.length > 0) {
      await messaging.sendEachForMulticast({
        tokens,
        notification: { title, body },
        data: {
          type: "NEW_FOLLOWER",
          followerUid,
        },
      });
    }
  }
);

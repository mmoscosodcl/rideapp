import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/workspaces/data/models/workspace_invite_model.dart';
import 'package:rideapp/features/workspaces/data/models/workspace_member_model.dart';
import 'package:rideapp/features/workspaces/data/models/workspace_model.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';
import 'package:rideapp/features/workspaces/domain/repositories/workspaces_repository.dart';

class FirebaseWorkspacesRepository implements WorkspacesRepository {
  FirebaseWorkspacesRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  final Random _random = Random.secure();

  CollectionReference<Map<String, dynamic>> get _workspacesRef =>
      _firestore.collection('workspaces');

  String _generateToken({int length = 24}) {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';
    return List<String>.generate(
      length,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
  }

  @override
  Stream<List<WorkspaceEntity>> watchWorkspaces(String uid) {
    return _workspacesRef
        .where('memberIds', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map(WorkspaceModel.fromFirestore)
          .where((ws) => !ws.isDeleted)
          .toList();
      list.sort((a, b) {
        if (a.type == WorkspaceType.personal &&
            b.type != WorkspaceType.personal) {
          return -1;
        }
        if (b.type == WorkspaceType.personal &&
            a.type != WorkspaceType.personal) {
          return 1;
        }
        return (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0));
      });
      return list;
    });
  }

  @override
  Future<WorkspaceEntity> ensureDefaultPersonalWorkspace({
    required String uid,
    required String displayName,
    required String baseCurrency,
  }) async {
    final existing = await _workspacesRef
        .where('memberIds', arrayContains: uid)
        .get();

    final active = existing.docs
        .map(WorkspaceModel.fromFirestore)
        .where((ws) => !ws.isDeleted)
        .toList();

    if (active.isNotEmpty) {
      return active.first;
    }

    return createWorkspace(
      name: 'Personal',
      type: WorkspaceType.personal,
      ownerUid: uid,
      ownerDisplayName: displayName,
      baseCurrency: baseCurrency,
    );
  }

  @override
  Future<WorkspaceEntity> createWorkspace({
    required String name,
    required WorkspaceType type,
    required String ownerUid,
    required String ownerDisplayName,
    required String baseCurrency,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const ValidationFailure('Workspace name cannot be empty.');
    }

    final wsRef = _workspacesRef.doc();
    final memberRef = wsRef.collection('members').doc(ownerUid);
    final now = DateTime.now();

    final model = WorkspaceModel(
      id: wsRef.id,
      name: trimmedName,
      type: type,
      ownerId: ownerUid,
      memberIds: <String>[ownerUid],
      baseCurrency: baseCurrency.toUpperCase(),
      activeEditors: <String, DateTime>{ownerUid: now},
      createdBy: ownerUid,
      createdAt: now,
      updatedBy: ownerUid,
      updatedAt: now,
      isDeleted: false,
      version: 1,
    );

    final ownerMember = WorkspaceMemberModel(
      uid: ownerUid,
      displayName: ownerDisplayName.trim().isEmpty
          ? 'Owner'
          : ownerDisplayName.trim(),
      role: WorkspaceRole.owner,
      invitedBy: ownerUid,
      joinedAt: now,
    );

    final batch = _firestore.batch();
    batch.set(wsRef, model.toCreateFirestore());
    batch.set(memberRef, ownerMember.toCreateFirestore());

    // Seed default categories for expenses & scores (Blueprint Section 2.D & 3).
    final defaultCategories = <Map<String, dynamic>>[
      {
        'name': 'Fuel & Rides',
        'icon': 'local_gas_station',
        'colorHex': '#1E88E5',
        'type': 'expense',
        'isDefault': true,
        'sortOrder': 0,
      },
      {
        'name': 'Food & Coffee',
        'icon': 'restaurant',
        'colorHex': '#FB8C00',
        'type': 'expense',
        'isDefault': true,
        'sortOrder': 1,
      },
      {
        'name': 'Route Quality',
        'icon': 'route',
        'colorHex': '#43A047',
        'type': 'score',
        'isDefault': true,
        'sortOrder': 2,
      },
    ];
    for (final cat in defaultCategories) {
      final catRef = wsRef.collection('categories').doc();
      batch.set(catRef, <String, dynamic>{
        'id': catRef.id,
        'workspaceId': wsRef.id,
        ...cat,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': ownerUid,
      });
    }

    await batch.commit();
    return model;
  }

  @override
  Future<void> softDeleteWorkspace({
    required WorkspaceEntity workspace,
    required String actorUid,
  }) async {
    await _workspacesRef.doc(workspace.id).update(
          WorkspaceModel.toSoftDeleteFirestore(
            workspace: workspace,
            actorUid: actorUid,
          ),
        );
  }

  @override
  Stream<List<WorkspaceMemberEntity>> watchMembers(String workspaceId) {
    return _workspacesRef
        .doc(workspaceId)
        .collection('members')
        .snapshots()
        .map((snapshot) {
      final members =
          snapshot.docs.map(WorkspaceMemberModel.fromFirestore).toList();
      members.sort((a, b) => a.role.index.compareTo(b.role.index));
      return members;
    });
  }

  @override
  Future<void> updateMemberRole({
    required String workspaceId,
    required String memberUid,
    required WorkspaceRole newRole,
  }) async {
    if (newRole == WorkspaceRole.owner) {
      throw const ValidationFailure('Owner role cannot be assigned directly.');
    }
    await _workspacesRef
        .doc(workspaceId)
        .collection('members')
        .doc(memberUid)
        .update(<String, dynamic>{
      'role': newRole.firestoreValue,
    });
  }

  @override
  Future<void> removeMember({
    required WorkspaceEntity workspace,
    required String memberUid,
  }) async {
    if (memberUid == workspace.ownerId) {
      throw const ValidationFailure('Workspace owner cannot be removed.');
    }
    final wsRef = _workspacesRef.doc(workspace.id);
    final memberRef = wsRef.collection('members').doc(memberUid);
    final batch = _firestore.batch();
    batch.delete(memberRef);
    batch.update(wsRef, <String, dynamic>{
      'memberIds': FieldValue.arrayRemove(<String>[memberUid]),
      'updatedBy': workspace.ownerId,
      'updatedAt': FieldValue.serverTimestamp(),
      'version': workspace.version + 1,
    });
    await batch.commit();
  }

  @override
  Stream<List<WorkspaceInviteEntity>> watchInvites(String workspaceId) {
    return _workspacesRef
        .doc(workspaceId)
        .collection('invites')
        .snapshots()
        .map((snapshot) {
      final invites =
          snapshot.docs.map(WorkspaceInviteModel.fromFirestore).toList();
      invites.sort(
        (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
      );
      return invites;
    });
  }

  @override
  Future<WorkspaceInviteEntity> createInvite({
    required String workspaceId,
    required String createdByUid,
    required WorkspaceRole role,
    String? email,
    Duration ttl = const Duration(days: 7),
  }) async {
    if (role == WorkspaceRole.owner) {
      throw const ValidationFailure('Invites cannot grant the owner role.');
    }
    final inviteRef =
        _workspacesRef.doc(workspaceId).collection('invites').doc();
    final now = DateTime.now();
    final trimmedEmail = email?.trim();

    final invite = WorkspaceInviteModel(
      id: inviteRef.id,
      workspaceId: workspaceId,
      email: (trimmedEmail != null && trimmedEmail.isNotEmpty)
          ? trimmedEmail
          : null,
      token: _generateToken(),
      role: role,
      expiresAt: now.add(ttl),
      createdBy: createdByUid,
      createdAt: now,
    );

    await inviteRef.set(invite.toCreateFirestore());
    return invite;
  }

  @override
  Future<WorkspaceInviteEntity?> getInvite({
    required String workspaceId,
    required String inviteId,
  }) async {
    final doc = await _workspacesRef
        .doc(workspaceId)
        .collection('invites')
        .doc(inviteId)
        .get();
    if (!doc.exists) return null;
    return WorkspaceInviteModel.fromFirestore(doc);
  }

  @override
  Future<void> acceptInvite({
    required String workspaceId,
    required String inviteId,
    required String token,
    required String joiningUid,
    required String joiningDisplayName,
  }) async {
    final wsRef = _workspacesRef.doc(workspaceId);
    final inviteRef = wsRef.collection('invites').doc(inviteId);
    final inviteSnap = await inviteRef.get();
    if (!inviteSnap.exists) {
      throw const FirestoreFailure('Invitation not found.');
    }

    final invite = WorkspaceInviteModel.fromFirestore(inviteSnap);
    if (!invite.isValid()) {
      throw const ValidationFailure(
        'Invitation is expired or already accepted.',
      );
    }
    if (invite.token != token) {
      throw const ValidationFailure('Invalid invitation token.');
    }

    final memberRef = wsRef.collection('members').doc(joiningUid);
    final member = WorkspaceMemberModel(
      uid: joiningUid,
      displayName: joiningDisplayName.trim().isEmpty
          ? 'Member'
          : joiningDisplayName.trim(),
      role: invite.role,
      invitedBy: invite.createdBy,
    );

    final batch = _firestore.batch();
    batch.update(inviteRef, <String, dynamic>{
      'acceptedAt': FieldValue.serverTimestamp(),
      'acceptedBy': joiningUid,
    });
    batch.set(memberRef, member.toCreateFirestore(inviteId: inviteId));
    batch.update(wsRef, <String, dynamic>{
      'memberIds': FieldValue.arrayUnion(<String>[joiningUid]),
    });
    await batch.commit();
  }

  @override
  Future<void> heartbeatPresence({
    required String workspaceId,
    required String uid,
  }) async {
    await _workspacesRef.doc(workspaceId).update(<String, dynamic>{
      'activeEditors.$uid': FieldValue.serverTimestamp(),
    });
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/attention_center/data/models/audit_entry_model.dart';
import 'package:rideapp/features/attention_center/data/models/notification_item_model.dart';
import 'package:rideapp/features/attention_center/domain/entities/audit_entry_entity.dart';
import 'package:rideapp/features/attention_center/domain/entities/notification_item_entity.dart';
import 'package:rideapp/features/attention_center/domain/repositories/attention_center_repository.dart';

class FirebaseAttentionCenterRepository implements AttentionCenterRepository {
  FirebaseAttentionCenterRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _notificationsRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('notifications');

  DocumentReference<Map<String, dynamic>> _wsDoc(String workspaceId) =>
      _firestore.collection('workspaces').doc(workspaceId);

  @override
  Stream<List<NotificationItemEntity>> watchNotifications(String uid) {
    return _notificationsRef(uid).snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => NotificationItemModel.fromFirestore(doc, uid: uid))
          .toList();
      list.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
      return list;
    });
  }

  @override
  Future<NotificationItemEntity> createNotification({
    required String uid,
    required String title,
    required String body,
    required NotificationType type,
    String? workspaceId,
    String? deepLinkRoute,
  }) async {
    final docRef = _notificationsRef(uid).doc();
    final now = DateTime.now();
    final model = NotificationItemModel(
      id: docRef.id,
      uid: uid,
      title: title.trim(),
      body: body.trim(),
      type: type,
      workspaceId: workspaceId,
      deepLinkRoute: deepLinkRoute,
      isRead: false,
      receivedAt: now,
    );
    await docRef.set(model.toCreateFirestore());
    return model;
  }

  @override
  Future<void> markAsRead({
    required String uid,
    required String notificationId,
  }) async {
    await _notificationsRef(uid)
        .doc(notificationId)
        .update(<String, dynamic>{'isRead': true});
  }

  @override
  Future<void> markAllAsRead({
    required String uid,
    required List<NotificationItemEntity> unreadItems,
  }) async {
    if (unreadItems.isEmpty) return;
    final batch = _firestore.batch();
    for (final item in unreadItems) {
      batch.update(
        _notificationsRef(uid).doc(item.id),
        <String, dynamic>{'isRead': true},
      );
    }
    await batch.commit();
  }

  @override
  Stream<List<AuditEntryEntity>> watchServerAuditLogs(String workspaceId) {
    return _wsDoc(workspaceId)
        .collection('audit_logs')
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map(
            (doc) => AuditEntryModel.fromServerFirestore(
              doc,
              workspaceId: workspaceId,
            ),
          )
          .toList();
      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list;
    });
  }

  @override
  Future<List<AuditEntryEntity>> loadEmbeddedAuditEntries(
    String workspaceId,
  ) async {
    const collections = <String>[
      'notes',
      'budgets',
      'expenses',
      'settlements',
      'scores',
    ];

    final snapshots = await Future.wait(
      collections.map((col) => _wsDoc(workspaceId).collection(col).get()),
    );

    final entries = <AuditEntryEntity>[];
    for (var i = 0; i < collections.length; i++) {
      final colName = collections[i];
      for (final doc in snapshots[i].docs) {
        entries.add(
          AuditEntryModel.fromEmbeddedDocument(
            doc,
            workspaceId: workspaceId,
            collectionName: colName,
          ),
        );
      }
    }

    entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return entries;
  }
}

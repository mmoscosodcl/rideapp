import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/attention_center/domain/entities/notification_item_entity.dart';

class NotificationItemModel extends NotificationItemEntity {
  const NotificationItemModel({
    required super.id,
    required super.uid,
    required super.title,
    required super.body,
    required super.type,
    super.workspaceId,
    super.deepLinkRoute,
    super.isRead,
    required super.receivedAt,
  });

  factory NotificationItemModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String uid,
  }) {
    final data = doc.data() ?? const <String, dynamic>{};
    return NotificationItemModel.fromMap(data, id: doc.id, uid: uid);
  }

  factory NotificationItemModel.fromMap(
    Map<String, dynamic> data, {
    required String id,
    required String uid,
  }) {
    final rawWs = data['workspaceId'] as String?;
    final rawRoute = data['deepLinkRoute'] as String?;
    return NotificationItemModel(
      id: (data['id'] as String?) ?? id,
      uid: (data['uid'] as String?) ?? uid,
      title: (data['title'] as String?) ?? 'Notification',
      body: (data['body'] as String?) ?? '',
      type: NotificationType.fromString(data['type'] as String?),
      workspaceId: (rawWs != null && rawWs.trim().isNotEmpty) ? rawWs : null,
      deepLinkRoute:
          (rawRoute != null && rawRoute.trim().isNotEmpty) ? rawRoute : null,
      isRead: (data['isRead'] as bool?) ?? false,
      receivedAt: _parseDateTime(data['receivedAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toCreateFirestore() {
    return <String, dynamic>{
      'id': id,
      'uid': uid,
      'title': title,
      'body': body,
      'type': type.firestoreValue,
      'workspaceId': workspaceId,
      'deepLinkRoute': deepLinkRoute,
      'isRead': isRead,
      'receivedAt': FieldValue.serverTimestamp(),
    };
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

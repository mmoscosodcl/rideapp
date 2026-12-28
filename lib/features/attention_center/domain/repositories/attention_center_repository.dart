import 'package:rideapp/features/attention_center/domain/entities/audit_entry_entity.dart';
import 'package:rideapp/features/attention_center/domain/entities/notification_item_entity.dart';

abstract class AttentionCenterRepository {
  Stream<List<NotificationItemEntity>> watchNotifications(String uid);

  Future<NotificationItemEntity> createNotification({
    required String uid,
    required String title,
    required String body,
    required NotificationType type,
    String? workspaceId,
    String? deepLinkRoute,
  });

  Future<void> markAsRead({
    required String uid,
    required String notificationId,
  });

  Future<void> markAllAsRead({
    required String uid,
    required List<NotificationItemEntity> unreadItems,
  });

  Stream<List<AuditEntryEntity>> watchServerAuditLogs(String workspaceId);

  Future<List<AuditEntryEntity>> loadEmbeddedAuditEntries(String workspaceId);
}

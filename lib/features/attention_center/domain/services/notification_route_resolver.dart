import 'package:rideapp/features/attention_center/domain/entities/notification_item_entity.dart';

/// Pure Blueprint Section 8 deep-link resolver mapping notification payloads
/// (FCM push data or Attention Center items) directly to GoRouter routes.
class NotificationRouteResolver {
  const NotificationRouteResolver._();

  static String resolveFromPayload(Map<String, dynamic> data) {
    final explicitRoute = (data['deepLinkRoute'] as String?)?.trim();
    if (explicitRoute != null && explicitRoute.startsWith('/')) {
      return explicitRoute;
    }

    final type = NotificationType.fromString(data['type'] as String?);
    final wsId = (data['workspaceId'] as String?)?.trim();

    switch (type) {
      case NotificationType.noteReminder:
        final noteId = (data['noteId'] as String?)?.trim();
        if (wsId != null &&
            wsId.isNotEmpty &&
            noteId != null &&
            noteId.isNotEmpty) {
          return '/workspaces/$wsId/notes/$noteId';
        }
        return '/notes';

      case NotificationType.workspaceInvite:
        final inviteId = (data['inviteId'] as String?)?.trim();
        final token = (data['token'] as String?)?.trim() ?? '';
        if (wsId != null &&
            wsId.isNotEmpty &&
            inviteId != null &&
            inviteId.isNotEmpty) {
          final query = token.isNotEmpty
              ? '?inviteId=$inviteId&token=$token'
              : '?inviteId=$inviteId';
          return '/workspaces/$wsId/join$query';
        }
        return '/workspaces';

      case NotificationType.budgetAlert:
      case NotificationType.expenseLogged:
      case NotificationType.settlementRecorded:
        return '/budgets';

      case NotificationType.newFollower:
        return '/community';

      case NotificationType.system:
        final scoreId = (data['scoreId'] as String?)?.trim();
        if (scoreId != null && scoreId.isNotEmpty) {
          return '/s/$scoreId';
        }
        return '/attention-center';
    }
  }

  static String resolveFromItem(NotificationItemEntity item) {
    return resolveFromPayload(<String, dynamic>{
      'type': item.type.firestoreValue,
      'workspaceId': item.workspaceId,
      'deepLinkRoute': item.deepLinkRoute,
    });
  }
}

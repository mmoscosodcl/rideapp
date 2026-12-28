import 'package:equatable/equatable.dart';

/// Domain notification types aligned with Blueprint Sections 7 & 8.
enum NotificationType {
  noteReminder('NOTE_REMINDER'),
  budgetAlert('BUDGET_ALERT'),
  expenseLogged('EXPENSE_LOGGED'),
  settlementRecorded('SETTLEMENT_RECORDED'),
  workspaceInvite('WORKSPACE_INVITE'),
  newFollower('NEW_FOLLOWER'),
  system('SYSTEM');

  const NotificationType(this.firestoreValue);

  final String firestoreValue;

  static NotificationType fromString(String? value) {
    final normalized = value?.toUpperCase();
    return NotificationType.values.firstWhere(
      (t) => t.firestoreValue == normalized,
      orElse: () => NotificationType.system,
    );
  }
}

enum NotificationCategoryFilter {
  all,
  budgets,
  reminders,
  social,
}

/// Domain entity representing `users/{uid}/notifications/{notificationId}`.
class NotificationItemEntity extends Equatable {
  const NotificationItemEntity({
    required this.id,
    required this.uid,
    required this.title,
    required this.body,
    required this.type,
    this.workspaceId,
    this.deepLinkRoute,
    this.isRead = false,
    required this.receivedAt,
  });

  final String id;
  final String uid;
  final String title;
  final String body;
  final NotificationType type;
  final String? workspaceId;
  final String? deepLinkRoute;
  final bool isRead;
  final DateTime receivedAt;

  bool matchesFilter(NotificationCategoryFilter filter) {
    switch (filter) {
      case NotificationCategoryFilter.all:
        return true;
      case NotificationCategoryFilter.budgets:
        return type == NotificationType.budgetAlert ||
            type == NotificationType.expenseLogged ||
            type == NotificationType.settlementRecorded;
      case NotificationCategoryFilter.reminders:
        return type == NotificationType.noteReminder;
      case NotificationCategoryFilter.social:
        return type == NotificationType.newFollower ||
            type == NotificationType.workspaceInvite;
    }
  }

  NotificationItemEntity copyWith({bool? isRead}) {
    return NotificationItemEntity(
      id: id,
      uid: uid,
      title: title,
      body: body,
      type: type,
      workspaceId: workspaceId,
      deepLinkRoute: deepLinkRoute,
      isRead: isRead ?? this.isRead,
      receivedAt: receivedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        uid,
        title,
        body,
        type,
        workspaceId,
        deepLinkRoute,
        isRead,
        receivedAt,
      ];
}

import 'package:equatable/equatable.dart';
import 'package:rideapp/features/attention_center/domain/entities/notification_item_entity.dart';

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();

  @override
  List<Object?> get props => [];
}

final class NotificationsStarted extends NotificationsEvent {
  const NotificationsStarted(this.uid);

  final String uid;

  @override
  List<Object?> get props => [uid];
}

final class NotificationsCleared extends NotificationsEvent {
  const NotificationsCleared();
}

final class NotificationsFilterChanged extends NotificationsEvent {
  const NotificationsFilterChanged(this.filter);

  final NotificationCategoryFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class NotificationCreateRequested extends NotificationsEvent {
  const NotificationCreateRequested({
    required this.title,
    required this.body,
    required this.type,
    this.workspaceId,
    this.deepLinkRoute,
  });

  final String title;
  final String body;
  final NotificationType type;
  final String? workspaceId;
  final String? deepLinkRoute;

  @override
  List<Object?> get props => [title, body, type, workspaceId, deepLinkRoute];
}

final class NotificationMarkedRead extends NotificationsEvent {
  const NotificationMarkedRead(this.notificationId);

  final String notificationId;

  @override
  List<Object?> get props => [notificationId];
}

final class NotificationsMarkedAllRead extends NotificationsEvent {
  const NotificationsMarkedAllRead();
}

final class NotificationsListUpdated extends NotificationsEvent {
  const NotificationsListUpdated(this.items);

  final List<NotificationItemEntity> items;

  @override
  List<Object?> get props => [items];
}

final class NotificationsStreamFailed extends NotificationsEvent {
  const NotificationsStreamFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

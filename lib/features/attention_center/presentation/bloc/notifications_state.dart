import 'package:equatable/equatable.dart';
import 'package:rideapp/features/attention_center/domain/entities/notification_item_entity.dart';

enum NotificationsLoadStatus { initial, loading, loaded, failure }

class NotificationsState extends Equatable {
  const NotificationsState({
    this.status = NotificationsLoadStatus.initial,
    this.currentUid,
    this.items = const <NotificationItemEntity>[],
    this.activeFilter = NotificationCategoryFilter.all,
    this.errorMessage,
  });

  final NotificationsLoadStatus status;
  final String? currentUid;
  final List<NotificationItemEntity> items;
  final NotificationCategoryFilter activeFilter;
  final String? errorMessage;

  int get unreadCount => items.where((item) => !item.isRead).length;

  List<NotificationItemEntity> get filteredItems => items
      .where((item) => item.matchesFilter(activeFilter))
      .toList(growable: false);

  NotificationsState copyWith({
    NotificationsLoadStatus? status,
    String? currentUid,
    bool clearUid = false,
    List<NotificationItemEntity>? items,
    NotificationCategoryFilter? activeFilter,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      currentUid: clearUid ? null : (currentUid ?? this.currentUid),
      items: items ?? this.items,
      activeFilter: activeFilter ?? this.activeFilter,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        currentUid,
        items,
        activeFilter,
        errorMessage,
      ];
}

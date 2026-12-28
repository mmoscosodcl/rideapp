import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/features/attention_center/domain/entities/notification_item_entity.dart';
import 'package:rideapp/features/attention_center/domain/repositories/attention_center_repository.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_event.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_state.dart';

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({
    required AttentionCenterRepository repository,
  })  : _repository = repository,
        super(const NotificationsState()) {
    on<NotificationsStarted>(_onStarted);
    on<NotificationsCleared>(_onCleared);
    on<NotificationsFilterChanged>(_onFilterChanged);
    on<NotificationsListUpdated>(_onListUpdated);
    on<NotificationsStreamFailed>(_onStreamFailed);
    on<NotificationCreateRequested>(_onCreateRequested);
    on<NotificationMarkedRead>(_onMarkedRead);
    on<NotificationsMarkedAllRead>(_onMarkedAllRead);
  }

  final AttentionCenterRepository _repository;
  StreamSubscription<List<NotificationItemEntity>>? _sub;

  Future<void> _onStarted(
    NotificationsStarted event,
    Emitter<NotificationsState> emit,
  ) async {
    await _sub?.cancel();
    emit(
      state.copyWith(
        status: NotificationsLoadStatus.loading,
        currentUid: event.uid,
        clearError: true,
      ),
    );
    _sub = _repository.watchNotifications(event.uid).listen(
          (items) => add(NotificationsListUpdated(items)),
          onError: (Object err) => add(NotificationsStreamFailed(err.toString())),
        );
  }

  Future<void> _onCleared(
    NotificationsCleared event,
    Emitter<NotificationsState> emit,
  ) async {
    await _sub?.cancel();
    _sub = null;
    emit(const NotificationsState());
  }

  void _onFilterChanged(
    NotificationsFilterChanged event,
    Emitter<NotificationsState> emit,
  ) {
    emit(state.copyWith(activeFilter: event.filter));
  }

  void _onListUpdated(
    NotificationsListUpdated event,
    Emitter<NotificationsState> emit,
  ) {
    emit(
      state.copyWith(
        status: NotificationsLoadStatus.loaded,
        items: event.items,
        clearError: true,
      ),
    );
  }

  void _onStreamFailed(
    NotificationsStreamFailed event,
    Emitter<NotificationsState> emit,
  ) {
    emit(
      state.copyWith(
        status: NotificationsLoadStatus.failure,
        errorMessage: event.message,
      ),
    );
  }

  Future<void> _onCreateRequested(
    NotificationCreateRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final uid = state.currentUid;
    if (uid == null) return;
    try {
      await _repository.createNotification(
        uid: uid,
        title: event.title,
        body: event.body,
        type: event.type,
        workspaceId: event.workspaceId,
        deepLinkRoute: event.deepLinkRoute,
      );
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onMarkedRead(
    NotificationMarkedRead event,
    Emitter<NotificationsState> emit,
  ) async {
    final uid = state.currentUid;
    if (uid == null) return;
    try {
      await _repository.markAsRead(
        uid: uid,
        notificationId: event.notificationId,
      );
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onMarkedAllRead(
    NotificationsMarkedAllRead event,
    Emitter<NotificationsState> emit,
  ) async {
    final uid = state.currentUid;
    if (uid == null) return;
    final unread = state.items.where((i) => !i.isRead).toList(growable: false);
    if (unread.isEmpty) return;
    try {
      await _repository.markAllAsRead(uid: uid, unreadItems: unread);
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}

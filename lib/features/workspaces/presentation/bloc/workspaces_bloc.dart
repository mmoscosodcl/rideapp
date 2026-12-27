import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/repositories/workspaces_repository.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_event.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_state.dart';

class WorkspacesBloc extends Bloc<WorkspacesEvent, WorkspacesState> {
  WorkspacesBloc({required WorkspacesRepository workspacesRepository})
      : _repository = workspacesRepository,
        super(const WorkspacesState()) {
    on<WorkspacesStarted>(_onStarted);
    on<WorkspacesCleared>(_onCleared);
    on<WorkspacesUpdated>(_onWorkspacesUpdated);
    on<WorkspaceSelected>(_onWorkspaceSelected);
    on<WorkspaceMembersUpdated>(_onMembersUpdated);
    on<WorkspaceInvitesUpdated>(_onInvitesUpdated);
    on<WorkspaceCreateRequested>(_onCreateRequested);
    on<WorkspaceSoftDeleteRequested>(_onSoftDeleteRequested);
    on<WorkspaceInviteCreateRequested>(_onInviteCreateRequested);
    on<WorkspaceMemberRoleUpdateRequested>(_onMemberRoleUpdateRequested);
    on<WorkspacePresenceHeartbeatRequested>(_onPresenceHeartbeat);
    on<WorkspaceFeedbackCleared>(_onFeedbackCleared);
  }

  final WorkspacesRepository _repository;
  StreamSubscription<List<WorkspaceEntity>>? _workspacesSub;
  StreamSubscription<List<WorkspaceMemberEntity>>? _membersSub;
  StreamSubscription<List<WorkspaceInviteEntity>>? _invitesSub;

  Future<void> _onStarted(
    WorkspacesStarted event,
    Emitter<WorkspacesState> emit,
  ) async {
    emit(
      state.copyWith(
        status: WorkspacesStatus.loading,
        currentUid: event.uid,
        clearError: true,
      ),
    );
    await _workspacesSub?.cancel();

    try {
      await _repository.ensureDefaultPersonalWorkspace(
        uid: event.uid,
        displayName: event.displayName,
        baseCurrency: event.baseCurrency,
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: WorkspacesStatus.failure,
          errorMessage: '$e',
        ),
      );
      return;
    }

    _workspacesSub = _repository.watchWorkspaces(event.uid).listen(
      (workspaces) => add(WorkspacesUpdated(workspaces)),
      onError: (Object error) {
        add(const WorkspaceFeedbackCleared());
      },
    );
  }

  Future<void> _onCleared(
    WorkspacesCleared event,
    Emitter<WorkspacesState> emit,
  ) async {
    await _workspacesSub?.cancel();
    await _membersSub?.cancel();
    await _invitesSub?.cancel();
    _workspacesSub = null;
    _membersSub = null;
    _invitesSub = null;
    emit(const WorkspacesState());
  }

  Future<void> _onWorkspacesUpdated(
    WorkspacesUpdated event,
    Emitter<WorkspacesState> emit,
  ) async {
    final workspaces = event.workspaces;
    final previousActive = state.activeWorkspaceId;
    final stillExists = previousActive != null &&
        workspaces.any((ws) => ws.id == previousActive);
    final nextActiveId = stillExists
        ? previousActive
        : (workspaces.isNotEmpty ? workspaces.first.id : null);

    emit(
      state.copyWith(
        status: WorkspacesStatus.loaded,
        workspaces: workspaces,
        activeWorkspaceId: nextActiveId,
        clearActiveWorkspaceId: nextActiveId == null,
      ),
    );

    if (nextActiveId != null && nextActiveId != previousActive) {
      await _subscribeToWorkspaceDetails(nextActiveId);
    } else if (nextActiveId == null) {
      await _membersSub?.cancel();
      await _invitesSub?.cancel();
      emit(state.copyWith(members: const [], invites: const []));
    }
  }

  Future<void> _onWorkspaceSelected(
    WorkspaceSelected event,
    Emitter<WorkspacesState> emit,
  ) async {
    emit(state.copyWith(activeWorkspaceId: event.workspaceId));
    await _subscribeToWorkspaceDetails(event.workspaceId);
    final uid = state.currentUid;
    if (uid != null) {
      add(
        WorkspacePresenceHeartbeatRequested(
          workspaceId: event.workspaceId,
          uid: uid,
        ),
      );
    }
  }

  Future<void> _subscribeToWorkspaceDetails(String workspaceId) async {
    await _membersSub?.cancel();
    await _invitesSub?.cancel();
    _membersSub = _repository.watchMembers(workspaceId).listen(
          (members) => add(WorkspaceMembersUpdated(members)),
          onError: (_) {},
        );
    _invitesSub = _repository.watchInvites(workspaceId).listen(
          (invites) => add(WorkspaceInvitesUpdated(invites)),
          onError: (_) {},
        );
  }

  void _onMembersUpdated(
    WorkspaceMembersUpdated event,
    Emitter<WorkspacesState> emit,
  ) {
    emit(state.copyWith(members: event.members));
  }

  void _onInvitesUpdated(
    WorkspaceInvitesUpdated event,
    Emitter<WorkspacesState> emit,
  ) {
    emit(state.copyWith(invites: event.invites));
  }

  Future<void> _onCreateRequested(
    WorkspaceCreateRequested event,
    Emitter<WorkspacesState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final created = await _repository.createWorkspace(
        name: event.name,
        type: event.type,
        ownerUid: event.ownerUid,
        ownerDisplayName: event.ownerDisplayName,
        baseCurrency: event.baseCurrency,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          activeWorkspaceId: created.id,
        ),
      );
      await _subscribeToWorkspaceDetails(created.id);
    } on Failure catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onSoftDeleteRequested(
    WorkspaceSoftDeleteRequested event,
    Emitter<WorkspacesState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      await _repository.softDeleteWorkspace(
        workspace: event.workspace,
        actorUid: event.actorUid,
      );
      emit(state.copyWith(isSubmitting: false));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onInviteCreateRequested(
    WorkspaceInviteCreateRequested event,
    Emitter<WorkspacesState> emit,
  ) async {
    emit(
      state.copyWith(
        isSubmitting: true,
        clearError: true,
        clearLatestInvite: true,
      ),
    );
    try {
      final invite = await _repository.createInvite(
        workspaceId: event.workspaceId,
        createdByUid: event.createdByUid,
        role: event.role,
        email: event.email,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          latestCreatedInvite: invite,
        ),
      );
    } on Failure catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onMemberRoleUpdateRequested(
    WorkspaceMemberRoleUpdateRequested event,
    Emitter<WorkspacesState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      await _repository.updateMemberRole(
        workspaceId: event.workspaceId,
        memberUid: event.memberUid,
        newRole: event.newRole,
      );
      emit(state.copyWith(isSubmitting: false));
    } on Failure catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onPresenceHeartbeat(
    WorkspacePresenceHeartbeatRequested event,
    Emitter<WorkspacesState> emit,
  ) async {
    try {
      await _repository.heartbeatPresence(
        workspaceId: event.workspaceId,
        uid: event.uid,
      );
    } catch (_) {
      // Ephemeral presence heartbeat failures are non-fatal.
    }
  }

  void _onFeedbackCleared(
    WorkspaceFeedbackCleared event,
    Emitter<WorkspacesState> emit,
  ) {
    emit(state.copyWith(clearError: true, clearLatestInvite: true));
  }

  @override
  Future<void> close() async {
    await _workspacesSub?.cancel();
    await _membersSub?.cancel();
    await _invitesSub?.cancel();
    return super.close();
  }
}

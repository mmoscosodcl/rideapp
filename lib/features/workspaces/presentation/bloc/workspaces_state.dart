import 'package:equatable/equatable.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';

enum WorkspacesStatus { initial, loading, loaded, failure }

class WorkspacesState extends Equatable {
  const WorkspacesState({
    this.status = WorkspacesStatus.initial,
    this.currentUid,
    this.workspaces = const <WorkspaceEntity>[],
    this.activeWorkspaceId,
    this.members = const <WorkspaceMemberEntity>[],
    this.invites = const <WorkspaceInviteEntity>[],
    this.latestCreatedInvite,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final WorkspacesStatus status;
  final String? currentUid;
  final List<WorkspaceEntity> workspaces;
  final String? activeWorkspaceId;
  final List<WorkspaceMemberEntity> members;
  final List<WorkspaceInviteEntity> invites;
  final WorkspaceInviteEntity? latestCreatedInvite;
  final bool isSubmitting;
  final String? errorMessage;

  WorkspaceEntity? get activeWorkspace {
    if (workspaces.isEmpty) return null;
    if (activeWorkspaceId != null) {
      for (final ws in workspaces) {
        if (ws.id == activeWorkspaceId) return ws;
      }
    }
    return workspaces.first;
  }

  WorkspaceRole? get currentUserRole {
    final uid = currentUid;
    if (uid == null) return null;
    for (final member in members) {
      if (member.uid == uid) return member.role;
    }
    final active = activeWorkspace;
    if (active != null && active.ownerId == uid) {
      return WorkspaceRole.owner;
    }
    return null;
  }

  WorkspacesState copyWith({
    WorkspacesStatus? status,
    String? currentUid,
    bool clearCurrentUid = false,
    List<WorkspaceEntity>? workspaces,
    String? activeWorkspaceId,
    bool clearActiveWorkspaceId = false,
    List<WorkspaceMemberEntity>? members,
    List<WorkspaceInviteEntity>? invites,
    WorkspaceInviteEntity? latestCreatedInvite,
    bool clearLatestInvite = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WorkspacesState(
      status: status ?? this.status,
      currentUid: clearCurrentUid ? null : (currentUid ?? this.currentUid),
      workspaces: workspaces ?? this.workspaces,
      activeWorkspaceId: clearActiveWorkspaceId
          ? null
          : (activeWorkspaceId ?? this.activeWorkspaceId),
      members: members ?? this.members,
      invites: invites ?? this.invites,
      latestCreatedInvite: clearLatestInvite
          ? null
          : (latestCreatedInvite ?? this.latestCreatedInvite),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        currentUid,
        workspaces,
        activeWorkspaceId,
        members,
        invites,
        latestCreatedInvite,
        isSubmitting,
        errorMessage,
      ];
}

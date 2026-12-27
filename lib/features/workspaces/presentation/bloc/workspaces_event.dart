import 'package:equatable/equatable.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';

abstract class WorkspacesEvent extends Equatable {
  const WorkspacesEvent();

  @override
  List<Object?> get props => [];
}

class WorkspacesStarted extends WorkspacesEvent {
  const WorkspacesStarted({
    required this.uid,
    required this.displayName,
    required this.baseCurrency,
  });

  final String uid;
  final String displayName;
  final String baseCurrency;

  @override
  List<Object?> get props => [uid, displayName, baseCurrency];
}

class WorkspacesCleared extends WorkspacesEvent {
  const WorkspacesCleared();
}

class WorkspacesUpdated extends WorkspacesEvent {
  const WorkspacesUpdated(this.workspaces);

  final List<WorkspaceEntity> workspaces;

  @override
  List<Object?> get props => [workspaces];
}

class WorkspaceSelected extends WorkspacesEvent {
  const WorkspaceSelected(this.workspaceId);

  final String workspaceId;

  @override
  List<Object?> get props => [workspaceId];
}

class WorkspaceMembersUpdated extends WorkspacesEvent {
  const WorkspaceMembersUpdated(this.members);

  final List<WorkspaceMemberEntity> members;

  @override
  List<Object?> get props => [members];
}

class WorkspaceInvitesUpdated extends WorkspacesEvent {
  const WorkspaceInvitesUpdated(this.invites);

  final List<WorkspaceInviteEntity> invites;

  @override
  List<Object?> get props => [invites];
}

class WorkspaceCreateRequested extends WorkspacesEvent {
  const WorkspaceCreateRequested({
    required this.name,
    required this.type,
    required this.ownerUid,
    required this.ownerDisplayName,
    required this.baseCurrency,
  });

  final String name;
  final WorkspaceType type;
  final String ownerUid;
  final String ownerDisplayName;
  final String baseCurrency;

  @override
  List<Object?> get props =>
      [name, type, ownerUid, ownerDisplayName, baseCurrency];
}

class WorkspaceSoftDeleteRequested extends WorkspacesEvent {
  const WorkspaceSoftDeleteRequested({
    required this.workspace,
    required this.actorUid,
  });

  final WorkspaceEntity workspace;
  final String actorUid;

  @override
  List<Object?> get props => [workspace, actorUid];
}

class WorkspaceInviteCreateRequested extends WorkspacesEvent {
  const WorkspaceInviteCreateRequested({
    required this.workspaceId,
    required this.createdByUid,
    required this.role,
    this.email,
  });

  final String workspaceId;
  final String createdByUid;
  final WorkspaceRole role;
  final String? email;

  @override
  List<Object?> get props => [workspaceId, createdByUid, role, email];
}

class WorkspaceMemberRoleUpdateRequested extends WorkspacesEvent {
  const WorkspaceMemberRoleUpdateRequested({
    required this.workspaceId,
    required this.memberUid,
    required this.newRole,
  });

  final String workspaceId;
  final String memberUid;
  final WorkspaceRole newRole;

  @override
  List<Object?> get props => [workspaceId, memberUid, newRole];
}

class WorkspacePresenceHeartbeatRequested extends WorkspacesEvent {
  const WorkspacePresenceHeartbeatRequested({
    required this.workspaceId,
    required this.uid,
  });

  final String workspaceId;
  final String uid;

  @override
  List<Object?> get props => [workspaceId, uid];
}

class WorkspaceFeedbackCleared extends WorkspacesEvent {
  const WorkspaceFeedbackCleared();
}

import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';

/// Contract for multi-tenant workspace CRUD, RBAC members, invites, and presence.
abstract class WorkspacesRepository {
  Stream<List<WorkspaceEntity>> watchWorkspaces(String uid);

  Future<WorkspaceEntity> ensureDefaultPersonalWorkspace({
    required String uid,
    required String displayName,
    required String baseCurrency,
  });

  Future<WorkspaceEntity> createWorkspace({
    required String name,
    required WorkspaceType type,
    required String ownerUid,
    required String ownerDisplayName,
    required String baseCurrency,
  });

  Future<void> softDeleteWorkspace({
    required WorkspaceEntity workspace,
    required String actorUid,
  });

  Stream<List<WorkspaceMemberEntity>> watchMembers(String workspaceId);

  Future<void> updateMemberRole({
    required String workspaceId,
    required String memberUid,
    required WorkspaceRole newRole,
  });

  Future<void> removeMember({
    required WorkspaceEntity workspace,
    required String memberUid,
  });

  Stream<List<WorkspaceInviteEntity>> watchInvites(String workspaceId);

  Future<WorkspaceInviteEntity> createInvite({
    required String workspaceId,
    required String createdByUid,
    required WorkspaceRole role,
    String? email,
    Duration ttl = const Duration(days: 7),
  });

  Future<WorkspaceInviteEntity?> getInvite({
    required String workspaceId,
    required String inviteId,
  });

  Future<void> acceptInvite({
    required String workspaceId,
    required String inviteId,
    required String token,
    required String joiningUid,
    required String joiningDisplayName,
  });

  Future<void> heartbeatPresence({
    required String workspaceId,
    required String uid,
  });
}

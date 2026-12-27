import 'package:equatable/equatable.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';

/// Domain entity representing `workspaces/{wsId}/members/{memberUid}`.
class WorkspaceMemberEntity extends Equatable {
  const WorkspaceMemberEntity({
    required this.uid,
    required this.displayName,
    required this.role,
    required this.invitedBy,
    this.joinedAt,
  });

  final String uid;
  final String displayName;
  final WorkspaceRole role;
  final String invitedBy;
  final DateTime? joinedAt;

  WorkspaceMemberEntity copyWith({
    String? displayName,
    WorkspaceRole? role,
  }) {
    return WorkspaceMemberEntity(
      uid: uid,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      invitedBy: invitedBy,
      joinedAt: joinedAt,
    );
  }

  @override
  List<Object?> get props => [uid, displayName, role, invitedBy, joinedAt];
}

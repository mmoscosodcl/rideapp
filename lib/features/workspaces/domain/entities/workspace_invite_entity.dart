import 'package:equatable/equatable.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';

/// Domain entity representing `workspaces/{wsId}/invites/{inviteId}`.
class WorkspaceInviteEntity extends Equatable {
  const WorkspaceInviteEntity({
    required this.id,
    required this.workspaceId,
    required this.token,
    required this.role,
    required this.expiresAt,
    required this.createdBy,
    this.email,
    this.acceptedAt,
    this.acceptedBy,
    this.createdAt,
  });

  final String id;
  final String workspaceId;
  final String? email;
  final String token;
  final WorkspaceRole role;
  final DateTime expiresAt;
  final DateTime? acceptedAt;
  final String? acceptedBy;
  final String createdBy;
  final DateTime? createdAt;

  bool get isAccepted => acceptedAt != null;

  bool isExpired({DateTime? now}) => (now ?? DateTime.now()).isAfter(expiresAt);

  bool isValid({DateTime? now}) => !isAccepted && !isExpired(now: now);

  /// Declarative GoRouter/Web deep link encoded into QR invites.
  String get inviteDeepLink =>
      'https://rideapp-mmoscoso.web.app/workspaces/$workspaceId/join?inviteId=$id&token=$token';

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        email,
        token,
        role,
        expiresAt,
        acceptedAt,
        acceptedBy,
        createdBy,
        createdAt,
      ];
}

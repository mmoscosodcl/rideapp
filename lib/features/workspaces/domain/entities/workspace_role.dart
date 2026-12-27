/// Role-Based Access Control (RBAC) roles defined in Blueprint Section 2.A.
enum WorkspaceRole {
  owner('owner'),
  admin('admin'),
  editor('editor'),
  viewer('viewer');

  const WorkspaceRole(this.firestoreValue);

  final String firestoreValue;

  static WorkspaceRole fromString(String? value) {
    return WorkspaceRole.values.firstWhere(
      (r) => r.firestoreValue == value,
      orElse: () => WorkspaceRole.viewer,
    );
  }

  /// Can create/edit notes, expenses, settlements, scores, and categories.
  bool get canEditContent =>
      this == WorkspaceRole.owner ||
      this == WorkspaceRole.admin ||
      this == WorkspaceRole.editor;

  /// Can create/update budgets, manage invites, and view audit logs.
  bool get canManageWorkspace =>
      this == WorkspaceRole.owner || this == WorkspaceRole.admin;

  /// Can manage member invitations and update non-owner roles.
  bool get canManageMembers =>
      this == WorkspaceRole.owner || this == WorkspaceRole.admin;

  /// Only owners can soft-delete the workspace or evict members.
  bool get canDeleteWorkspace => this == WorkspaceRole.owner;

  bool get canEvictMembers => this == WorkspaceRole.owner;

  bool get canViewAuditLogs =>
      this == WorkspaceRole.owner || this == WorkspaceRole.admin;

  /// Non-owner roles assignable via invite or role-change UI.
  static const List<WorkspaceRole> assignableRoles = <WorkspaceRole>[
    WorkspaceRole.admin,
    WorkspaceRole.editor,
    WorkspaceRole.viewer,
  ];

  /// Checks whether this role can assign [targetRole] to another member.
  bool canAssignRole(WorkspaceRole targetRole) {
    if (targetRole == WorkspaceRole.owner) return false;
    return canManageMembers;
  }
}

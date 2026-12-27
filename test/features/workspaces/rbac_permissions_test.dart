import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';

void main() {
  group('WorkspaceRole RBAC permissions', () {
    test('owner has full permissions including workspace deletion and eviction',
        () {
      const role = WorkspaceRole.owner;
      expect(role.canEditContent, isTrue);
      expect(role.canManageWorkspace, isTrue);
      expect(role.canManageMembers, isTrue);
      expect(role.canDeleteWorkspace, isTrue);
      expect(role.canEvictMembers, isTrue);
      expect(role.canViewAuditLogs, isTrue);
      expect(role.canAssignRole(WorkspaceRole.admin), isTrue);
      expect(role.canAssignRole(WorkspaceRole.editor), isTrue);
      expect(role.canAssignRole(WorkspaceRole.viewer), isTrue);
      expect(role.canAssignRole(WorkspaceRole.owner), isFalse);
    });

    test('admin manages members, budgets, and audit logs but cannot delete workspace',
        () {
      const role = WorkspaceRole.admin;
      expect(role.canEditContent, isTrue);
      expect(role.canManageWorkspace, isTrue);
      expect(role.canManageMembers, isTrue);
      expect(role.canViewAuditLogs, isTrue);
      expect(role.canDeleteWorkspace, isFalse);
      expect(role.canEvictMembers, isFalse);
      expect(role.canAssignRole(WorkspaceRole.editor), isTrue);
      expect(role.canAssignRole(WorkspaceRole.owner), isFalse);
    });

    test('editor edits content only and cannot manage members or delete', () {
      const role = WorkspaceRole.editor;
      expect(role.canEditContent, isTrue);
      expect(role.canManageWorkspace, isFalse);
      expect(role.canManageMembers, isFalse);
      expect(role.canViewAuditLogs, isFalse);
      expect(role.canDeleteWorkspace, isFalse);
      expect(role.canAssignRole(WorkspaceRole.viewer), isFalse);
    });

    test('viewer is strictly read-only', () {
      const role = WorkspaceRole.viewer;
      expect(role.canEditContent, isFalse);
      expect(role.canManageWorkspace, isFalse);
      expect(role.canManageMembers, isFalse);
      expect(role.canViewAuditLogs, isFalse);
      expect(role.canDeleteWorkspace, isFalse);
      expect(role.canEvictMembers, isFalse);
    });

    test('fromString falls back safely to least-privileged viewer role', () {
      expect(WorkspaceRole.fromString('owner'), WorkspaceRole.owner);
      expect(WorkspaceRole.fromString('admin'), WorkspaceRole.admin);
      expect(WorkspaceRole.fromString('editor'), WorkspaceRole.editor);
      expect(WorkspaceRole.fromString('viewer'), WorkspaceRole.viewer);
      expect(WorkspaceRole.fromString('superadmin'), WorkspaceRole.viewer);
      expect(WorkspaceRole.fromString(null), WorkspaceRole.viewer);
    });
  });
}

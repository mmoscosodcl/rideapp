import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_event.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_state.dart';
import 'package:rideapp/features/workspaces/presentation/widgets/invite_qr_sheet.dart';

class WorkspaceDetailScreen extends StatefulWidget {
  const WorkspaceDetailScreen({
    super.key,
    required this.workspaceId,
  });

  final String workspaceId;

  @override
  State<WorkspaceDetailScreen> createState() => _WorkspaceDetailScreenState();
}

class _WorkspaceDetailScreenState extends State<WorkspaceDetailScreen> {
  @override
  void initState() {
    super.initState();
    context
        .read<WorkspacesBloc>()
        .add(WorkspaceSelected(widget.workspaceId));
  }

  String _roleLabel(AppLocalizations l10n, WorkspaceRole role) {
    return switch (role) {
      WorkspaceRole.owner => l10n.workspaceRoleOwner,
      WorkspaceRole.admin => l10n.workspaceRoleAdmin,
      WorkspaceRole.editor => l10n.workspaceRoleEditor,
      WorkspaceRole.viewer => l10n.workspaceRoleViewer,
    };
  }

  Future<void> _showInviteDialog(
    BuildContext context,
    WorkspaceEntity workspace,
  ) async {
    final uid = context.read<AuthBloc>().state.session?.uid;
    if (uid == null) return;

    final result = await showDialog<_InviteDialogResult>(
      context: context,
      builder: (_) => const _InviteMemberDialog(),
    );

    if (result != null && context.mounted) {
      context.read<WorkspacesBloc>().add(
            WorkspaceInviteCreateRequested(
              workspaceId: workspace.id,
              createdByUid: uid,
              role: result.role,
              email: result.email,
            ),
          );
    }
  }

  void _openQrSheet(
    BuildContext context,
    WorkspaceEntity workspace,
    WorkspaceInviteEntity invite,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => InviteQrSheet(
        workspaceName: workspace.name,
        invite: invite,
      ),
    );
  }

  Future<void> _confirmSoftDelete(
    BuildContext context,
    WorkspaceEntity workspace,
  ) async {
    final l10n = AppLocalizations.of(context);
    final uid = context.read<AuthBloc>().state.session?.uid;
    if (uid == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.workspaceSoftDeleteAction),
        content: Text(l10n.workspaceSoftDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(l10n.workspaceSoftDeleteAction),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<WorkspacesBloc>().add(
            WorkspaceSoftDeleteRequested(workspace: workspace, actorUid: uid),
          );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return BlocConsumer<WorkspacesBloc, WorkspacesState>(
      listenWhen: (prev, curr) =>
          prev.latestCreatedInvite != curr.latestCreatedInvite &&
          curr.latestCreatedInvite != null,
      listener: (context, state) {
        final invite = state.latestCreatedInvite;
        final ws = state.activeWorkspace;
        if (invite != null && ws != null) {
          context.read<WorkspacesBloc>().add(const WorkspaceFeedbackCleared());
          _openQrSheet(context, ws, invite);
        }
      },
      builder: (context, state) {
        final workspace = state.workspaces
            .where((w) => w.id == widget.workspaceId)
            .firstOrNull;
        if (workspace == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.workspaceTitle)),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final myRole = state.currentUserRole ?? WorkspaceRole.viewer;
        final onlineUids = workspace.onlineEditorUids().toSet();

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: theme.colorScheme.inversePrimary,
              title: Text(workspace.name),
              actions: [
                if (myRole.canManageMembers)
                  IconButton(
                    key: const Key('workspace_invite_button'),
                    icon: const Icon(Icons.qr_code_2),
                    tooltip: l10n.workspaceInviteMember,
                    onPressed: () => _showInviteDialog(context, workspace),
                  ),
              ],
              bottom: TabBar(
                tabs: [
                  Tab(
                    icon: const Icon(Icons.group),
                    text: l10n.workspaceMembersTab,
                  ),
                  Tab(
                    icon: const Icon(Icons.qr_code),
                    text: l10n.workspaceInvitesTab,
                  ),
                  Tab(
                    icon: const Icon(Icons.settings),
                    text: l10n.workspaceSettingsTab,
                  ),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                // Tab 1: Members & RBAC
                ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.members.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final member = state.members[index];
                    final isOnline = onlineUids.contains(member.uid);
                    final canChangeRole = myRole.canManageMembers &&
                        member.role != WorkspaceRole.owner;

                    return Card(
                      child: ListTile(
                        leading: Stack(
                          children: [
                            CircleAvatar(
                              child: Text(
                                member.displayName.isNotEmpty
                                    ? member.displayName[0].toUpperCase()
                                    : 'M',
                              ),
                            ),
                            if (isOnline)
                              const Positioned(
                                right: 0,
                                bottom: 0,
                                child: CircleAvatar(
                                  radius: 5,
                                  backgroundColor: Colors.green,
                                ),
                              ),
                          ],
                        ),
                        title: Text(member.displayName),
                        subtitle: Text(
                          isOnline
                              ? '${_roleLabel(l10n, member.role)} • ${l10n.workspaceOnlineNow}'
                              : _roleLabel(l10n, member.role),
                        ),
                        trailing: canChangeRole
                            ? DropdownButton<WorkspaceRole>(
                                value: member.role,
                                underline: const SizedBox.shrink(),
                                items: WorkspaceRole.assignableRoles
                                    .map(
                                      (r) => DropdownMenuItem<WorkspaceRole>(
                                        value: r,
                                        child: Text(_roleLabel(l10n, r)),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (newRole) {
                                  if (newRole == null) return;
                                  context.read<WorkspacesBloc>().add(
                                        WorkspaceMemberRoleUpdateRequested(
                                          workspaceId: workspace.id,
                                          memberUid: member.uid,
                                          newRole: newRole,
                                        ),
                                      );
                                },
                              )
                            : Chip(
                                label: Text(_roleLabel(l10n, member.role)),
                              ),
                      ),
                    );
                  },
                ),

                // Tab 2: Active Invites
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (myRole.canManageMembers)
                        FilledButton.icon(
                          key: const Key('workspace_generate_qr_button'),
                          onPressed: () =>
                              _showInviteDialog(context, workspace),
                          icon: const Icon(Icons.qr_code_2),
                          label: Text(l10n.workspaceInviteGenerate),
                        ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: state.invites.isEmpty
                            ? Center(
                                child: Text(
                                  l10n.workspaceInviteScanHint,
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : ListView.separated(
                                itemCount: state.invites.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final invite = state.invites[index];
                                  return Card(
                                    child: ListTile(
                                      leading: const Icon(Icons.qr_code),
                                      title: Text(
                                        invite.email ??
                                            _roleLabel(l10n, invite.role),
                                      ),
                                      subtitle: Text(
                                        '${_roleLabel(l10n, invite.role)} • ${invite.token.substring(0, invite.token.length >= 8 ? 8 : invite.token.length)}…',
                                      ),
                                      trailing: IconButton(
                                        icon: const Icon(Icons.qr_code_scanner),
                                        onPressed: () => _openQrSheet(
                                          context,
                                          workspace,
                                          invite,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),

                // Tab 3: Workspace Settings & Audit-Safe Soft Delete
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.workspaces_outline),
                            title: Text(l10n.workspaceNameLabel),
                            trailing: Text(workspace.name),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.category_outlined),
                            title: Text(l10n.workspaceTypeLabel),
                            trailing: Text(workspace.type.firestoreValue),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.currency_exchange),
                            title: Text(l10n.profileBaseCurrencyLabel),
                            trailing: Text(workspace.baseCurrency),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.history),
                            title: const Text('Version'),
                            trailing: Text('v${workspace.version}'),
                          ),
                        ],
                      ),
                    ),
                    if (myRole.canViewAuditLogs) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: ListTile(
                          key: const Key('workspace_audit_trail_tile'),
                          leading: Icon(
                            Icons.fact_check_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          title: Text(
                            l10n.auditTrailAction,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(l10n.auditTrailSubtitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              context.push('/workspaces/${workspace.id}/audit'),
                        ),
                      ),
                    ],
                    if (myRole.canDeleteWorkspace &&
                        workspace.type != WorkspaceType.personal) ...[
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        key: const Key('workspace_soft_delete_button'),
                        onPressed: () => _confirmSoftDelete(context, workspace),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                          side: BorderSide(color: theme.colorScheme.error),
                        ),
                        icon: const Icon(Icons.archive_outlined),
                        label: Text(l10n.workspaceSoftDeleteAction),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InviteDialogResult {
  const _InviteDialogResult({required this.role, this.email});

  final WorkspaceRole role;
  final String? email;
}

class _InviteMemberDialog extends StatefulWidget {
  const _InviteMemberDialog();

  @override
  State<_InviteMemberDialog> createState() => _InviteMemberDialogState();
}

class _InviteMemberDialogState extends State<_InviteMemberDialog> {
  final _emailCtrl = TextEditingController();
  WorkspaceRole _selectedRole = WorkspaceRole.editor;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  String _roleLabel(AppLocalizations l10n, WorkspaceRole role) {
    return switch (role) {
      WorkspaceRole.owner => l10n.workspaceRoleOwner,
      WorkspaceRole.admin => l10n.workspaceRoleAdmin,
      WorkspaceRole.editor => l10n.workspaceRoleEditor,
      WorkspaceRole.viewer => l10n.workspaceRoleViewer,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(l10n.workspaceInviteMember),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('invite_email_input'),
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: l10n.workspaceInviteEmailOptional,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<WorkspaceRole>(
            key: const Key('invite_role_dropdown'),
            initialValue: _selectedRole,
            decoration: InputDecoration(
              labelText: l10n.workspaceInviteRoleLabel,
              border: const OutlineInputBorder(),
            ),
            items: WorkspaceRole.assignableRoles
                .map(
                  (r) => DropdownMenuItem<WorkspaceRole>(
                    value: r,
                    child: Text(_roleLabel(l10n, r)),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedRole = val);
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton.icon(
          key: const Key('invite_generate_submit'),
          onPressed: () => Navigator.pop(
            context,
            _InviteDialogResult(
              role: _selectedRole,
              email: _emailCtrl.text.trim(),
            ),
          ),
          icon: const Icon(Icons.qr_code),
          label: Text(l10n.workspaceInviteGenerate),
        ),
      ],
    );
  }
}

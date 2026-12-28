import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rideapp/core/constants/app_constants.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_bloc.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_state.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_event.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_state.dart';

class WorkspaceSelectorScreen extends StatelessWidget {
  const WorkspaceSelectorScreen({super.key});

  Future<void> _showCreateWorkspaceDialog(BuildContext context) async {
    final authState = context.read<AuthBloc>().state;
    final uid = authState.session?.uid;
    if (uid == null) return;

    final displayName = authState.profile?.displayName ??
        authState.session?.displayName ??
        'Rider';
    final defaultCurrency = authState.profile?.preferences.baseCurrency ??
        AppConstants.defaultCurrency;

    final result = await showDialog<_CreateWorkspaceResult>(
      context: context,
      builder: (_) => _CreateWorkspaceDialog(
        initialCurrency: AppConstants.supportedCurrencies
                .contains(defaultCurrency)
            ? defaultCurrency
            : AppConstants.defaultCurrency,
      ),
    );

    if (result != null && context.mounted) {
      context.read<WorkspacesBloc>().add(
            WorkspaceCreateRequested(
              name: result.name,
              type: result.type,
              ownerUid: uid,
              ownerDisplayName: displayName,
              baseCurrency: result.currency,
            ),
          );
    }
  }

  IconData _iconForType(WorkspaceType type) {
    return switch (type) {
      WorkspaceType.personal => Icons.person_outline,
      WorkspaceType.family => Icons.family_restroom,
      WorkspaceType.group => Icons.groups_outlined,
    };
  }

  String _labelForType(AppLocalizations l10n, WorkspaceType type) {
    return switch (type) {
      WorkspaceType.personal => l10n.workspaceTypePersonal,
      WorkspaceType.family => l10n.workspaceTypeFamily,
      WorkspaceType.group => l10n.workspaceTypeGroup,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.inversePrimary,
        title: Text(l10n.workspaceTitle),
        actions: [
          IconButton(
            key: const Key('workspaces_community_button'),
            icon: const Icon(Icons.people_outline),
            tooltip: l10n.socialCommunityTitle,
            onPressed: () => context.push('/community'),
          ),
          BlocBuilder<NotificationsBloc, NotificationsState>(
            builder: (context, notifState) {
              return IconButton(
                key: const Key('workspaces_attention_button'),
                icon: Badge(
                  isLabelVisible: notifState.unreadCount > 0,
                  label: Text('${notifState.unreadCount}'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                tooltip: l10n.attentionCenterTitle,
                onPressed: () => context.push('/attention-center'),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<WorkspacesBloc, WorkspacesState>(
        listenWhen: (prev, curr) => prev.errorMessage != curr.errorMessage,
        listener: (context, state) {
          final error = state.errorMessage;
          if (error != null && error.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(error),
                backgroundColor: theme.colorScheme.error,
              ),
            );
            context.read<WorkspacesBloc>().add(const WorkspaceFeedbackCleared());
          }
        },
        builder: (context, state) {
          if (state.status == WorkspacesStatus.loading &&
              state.workspaces.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.workspaces.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.workspaces_outline,
                      size: 64,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.workspaceEmptyState,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            );
          }

          final activeId = state.activeWorkspace?.id;

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: state.workspaces.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final ws = state.workspaces[index];
              final isActive = ws.id == activeId;
              final onlineCount = ws.onlineEditorUids().length;

              return Card(
                elevation: isActive ? 3 : 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: isActive
                      ? BorderSide(color: theme.colorScheme.primary, width: 1.5)
                      : BorderSide.none,
                ),
                child: InkWell(
                  key: Key('workspace_card_${ws.id}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    context
                        .read<WorkspacesBloc>()
                        .add(WorkspaceSelected(ws.id));
                    context.push('/workspaces/${ws.id}');
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: isActive
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.surfaceContainerHighest,
                          child: Icon(
                            _iconForType(ws.type),
                            color: isActive
                                ? theme.colorScheme.onPrimaryContainer
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ws.name,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (isActive)
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(l10n.workspaceActiveBadge),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '${_labelForType(l10n, ws.type)} • ${ws.baseCurrency}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    '${ws.memberIds.length} ${l10n.workspaceMembersTab.toLowerCase()}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  if (onlineCount > 0)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.circle,
                                          size: 8,
                                          color: Colors.green,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          l10n.workspaceOnlineNow,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(color: Colors.green),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('workspace_create_fab'),
        onPressed: () => _showCreateWorkspaceDialog(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.workspaceCreateAction),
      ),
    );
  }
}

class _CreateWorkspaceResult {
  const _CreateWorkspaceResult({
    required this.name,
    required this.type,
    required this.currency,
  });

  final String name;
  final WorkspaceType type;
  final String currency;
}

class _CreateWorkspaceDialog extends StatefulWidget {
  const _CreateWorkspaceDialog({required this.initialCurrency});

  final String initialCurrency;

  @override
  State<_CreateWorkspaceDialog> createState() => _CreateWorkspaceDialogState();
}

class _CreateWorkspaceDialogState extends State<_CreateWorkspaceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  WorkspaceType _selectedType = WorkspaceType.group;
  late String _selectedCurrency;

  @override
  void initState() {
    super.initState();
    _selectedCurrency = widget.initialCurrency;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(l10n.workspaceCreateTitle),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('workspace_name_input'),
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.workspaceNameLabel,
                  border: const OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return l10n.workspaceNameError;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Text(
                l10n.workspaceTypeLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              SegmentedButton<WorkspaceType>(
                key: const Key('workspace_type_segmented'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment<WorkspaceType>(
                    value: WorkspaceType.personal,
                    label: Text(l10n.workspaceTypePersonal),
                  ),
                  ButtonSegment<WorkspaceType>(
                    value: WorkspaceType.family,
                    label: Text(l10n.workspaceTypeFamily),
                  ),
                  ButtonSegment<WorkspaceType>(
                    value: WorkspaceType.group,
                    label: Text(l10n.workspaceTypeGroup),
                  ),
                ],
                selected: <WorkspaceType>{_selectedType},
                onSelectionChanged: (sel) {
                  setState(() => _selectedType = sel.first);
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const Key('workspace_currency_dropdown'),
                initialValue: _selectedCurrency,
                decoration: InputDecoration(
                  labelText: l10n.profileBaseCurrencyLabel,
                  border: const OutlineInputBorder(),
                ),
                items: AppConstants.supportedCurrencies
                    .map(
                      (code) => DropdownMenuItem<String>(
                        value: code,
                        child: Text(code),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedCurrency = val);
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('workspace_create_submit'),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(
                context,
                _CreateWorkspaceResult(
                  name: _nameController.text.trim(),
                  type: _selectedType,
                  currency: _selectedCurrency,
                ),
              );
            }
          },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

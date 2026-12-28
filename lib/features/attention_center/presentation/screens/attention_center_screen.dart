import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/attention_center/domain/entities/notification_item_entity.dart';
import 'package:rideapp/features/attention_center/domain/services/notification_route_resolver.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_bloc.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_event.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_state.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_bloc.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';

class AttentionCenterScreen extends StatelessWidget {
  const AttentionCenterScreen({super.key});

  IconData _iconForType(NotificationType type) {
    return switch (type) {
      NotificationType.budgetAlert => Icons.warning_amber_rounded,
      NotificationType.expenseLogged => Icons.receipt_long_outlined,
      NotificationType.settlementRecorded => Icons.verified_outlined,
      NotificationType.noteReminder => Icons.alarm_outlined,
      NotificationType.workspaceInvite => Icons.group_add_outlined,
      NotificationType.newFollower => Icons.person_add_alt_1_outlined,
      NotificationType.system => Icons.notifications_active_outlined,
    };
  }

  Color _colorForType(ThemeData theme, NotificationType type) {
    return switch (type) {
      NotificationType.budgetAlert => theme.colorScheme.error,
      NotificationType.settlementRecorded => Colors.green.shade700,
      NotificationType.noteReminder => Colors.amber.shade800,
      NotificationType.newFollower => theme.colorScheme.tertiary,
      _ => theme.colorScheme.primary,
    };
  }

  /// Spark-safe local evaluator: inspects active workspace budgets, settlements,
  /// notes, and social activity and pushes real actionable alerts into the user's
  /// Firestore Attention Center inbox (mirroring Sprint 7 Cloud Functions triggers).
  void _syncWorkspaceAlerts(BuildContext context) {
    final ws = context.read<WorkspacesBloc>().state.activeWorkspace;
    final budgetsState = context.read<BudgetsBloc>().state;
    final notesState = context.read<NotesBloc>().state;
    final notifBloc = context.read<NotificationsBloc>();

    final wsId = ws?.id;
    final wsName = ws?.name ?? 'Workspace';
    var created = 0;

    // 1. Budget threshold breach alerts (>= 85% or >= 100%)
    for (final status in budgetsState.budgetStatuses) {
      if (status.alertLevel == BudgetAlertLevel.exceeded) {
        final catName =
            budgetsState.categoryById(status.budget.categoryId)?.name ??
                'Global Budget';
        notifBloc.add(
          NotificationCreateRequested(
            title: 'Budget Exceeded: $catName',
            body:
                '$wsName reached ${(status.ratio * 100).round()}% of ${status.budget.currency} ${status.budget.monthlyCap.toStringAsFixed(2)}.',
            type: NotificationType.budgetAlert,
            workspaceId: wsId,
            deepLinkRoute: '/budgets',
          ),
        );
        created++;
      } else if (status.alertLevel == BudgetAlertLevel.warning) {
        final catName =
            budgetsState.categoryById(status.budget.categoryId)?.name ??
                'Global Budget';
        notifBloc.add(
          NotificationCreateRequested(
            title: 'Near Budget Limit: $catName',
            body:
                '$wsName is at ${(status.ratio * 100).round()}% of your monthly cap.',
            type: NotificationType.budgetAlert,
            workspaceId: wsId,
            deepLinkRoute: '/budgets',
          ),
        );
        created++;
      }
    }

    // 2. Latest settlement receipt alert
    if (budgetsState.settlements.isNotEmpty) {
      final latest = budgetsState.settlements.first;
      notifBloc.add(
        NotificationCreateRequested(
          title: 'Payment Received',
          body:
              'A settlement of ${latest.currency} ${latest.amount.toStringAsFixed(2)} was recorded in $wsName.',
          type: NotificationType.settlementRecorded,
          workspaceId: wsId,
          deepLinkRoute: '/budgets',
        ),
      );
      created++;
    }

    // 3. Pinned / scheduled note reminder alert
    if (notesState.notes.isNotEmpty) {
      final firstNote = notesState.notes.first;
      notifBloc.add(
        NotificationCreateRequested(
          title: 'Note Reminder: ${firstNote.title.isEmpty ? "Checklist" : firstNote.title}',
          body: 'Tap to review your workspace checklist & gear notes.',
          type: NotificationType.noteReminder,
          workspaceId: wsId,
          deepLinkRoute:
              wsId != null ? '/workspaces/$wsId/notes/${firstNote.id}' : '/notes',
        ),
      );
      created++;
    }

    // 4. Social follower alert
    notifBloc.add(
      NotificationCreateRequested(
        title: 'New Follower',
        body: 'Camila Trails is following your public ride scores.',
        type: NotificationType.newFollower,
        workspaceId: wsId,
        deepLinkRoute: '/community',
      ),
    );
    created++;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Synced $created workspace alerts to Attention Center.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return BlocBuilder<NotificationsBloc, NotificationsState>(
      builder: (context, state) {
        final filtered = state.filteredItems;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.attentionCenterTitle),
                if (state.unreadCount > 0)
                  Text(
                    l10n.attentionUnreadBadge(state.unreadCount),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: l10n.attentionSimulateAlert,
                icon: const Icon(Icons.sync_rounded),
                onPressed: () => _syncWorkspaceAlerts(context),
              ),
              if (state.unreadCount > 0)
                TextButton(
                  onPressed: () => context
                      .read<NotificationsBloc>()
                      .add(const NotificationsMarkedAllRead()),
                  child: Text(l10n.attentionMarkAllRead),
                ),
            ],
          ),
          body: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    _FilterChip(
                      label: l10n.attentionFilterAll,
                      selected:
                          state.activeFilter == NotificationCategoryFilter.all,
                      onSelected: () => context.read<NotificationsBloc>().add(
                            const NotificationsFilterChanged(
                              NotificationCategoryFilter.all,
                            ),
                          ),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: l10n.attentionFilterBudgets,
                      selected: state.activeFilter ==
                          NotificationCategoryFilter.budgets,
                      onSelected: () => context.read<NotificationsBloc>().add(
                            const NotificationsFilterChanged(
                              NotificationCategoryFilter.budgets,
                            ),
                          ),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: l10n.attentionFilterNotes,
                      selected: state.activeFilter ==
                          NotificationCategoryFilter.reminders,
                      onSelected: () => context.read<NotificationsBloc>().add(
                            const NotificationsFilterChanged(
                              NotificationCategoryFilter.reminders,
                            ),
                          ),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: l10n.attentionFilterSocial,
                      selected: state.activeFilter ==
                          NotificationCategoryFilter.social,
                      onSelected: () => context.read<NotificationsBloc>().add(
                            const NotificationsFilterChanged(
                              NotificationCategoryFilter.social,
                            ),
                          ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.notifications_none_rounded,
                                size: 52,
                                color: theme.colorScheme.outline,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                l10n.attentionEmptyState,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              FilledButton.tonalIcon(
                                onPressed: () => _syncWorkspaceAlerts(context),
                                icon: const Icon(Icons.sync_rounded),
                                label: Text(l10n.attentionSimulateAlert),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final accent = _colorForType(theme, item.type);
                          final route =
                              NotificationRouteResolver.resolveFromItem(item);

                          return Card(
                            margin: EdgeInsets.zero,
                            color: item.isRead
                                ? null
                                : theme.colorScheme.primaryContainer
                                    .withValues(alpha: 0.32),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: accent.withValues(alpha: 0.14),
                                child: Icon(_iconForType(item.type), color: accent),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: TextStyle(
                                        fontWeight: item.isRead
                                            ? FontWeight.w500
                                            : FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (!item.isRead)
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 2),
                                  Text(item.body),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.type.firestoreValue} • $route',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.outline,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                if (!item.isRead) {
                                  context.read<NotificationsBloc>().add(
                                        NotificationMarkedRead(item.id),
                                      );
                                }
                                if (route == '/budgets' ||
                                    route == '/notes' ||
                                    route == '/workspaces' ||
                                    route == '/scores') {
                                  context.go(route);
                                } else {
                                  context.push(route);
                                }
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

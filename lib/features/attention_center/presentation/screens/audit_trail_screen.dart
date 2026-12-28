import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/attention_center/domain/entities/audit_entry_entity.dart';
import 'package:rideapp/features/attention_center/domain/repositories/attention_center_repository.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';

/// Workspace Audit Trail viewer for `owner` and `admin` roles (Blueprint Section 2.G).
///
/// Merges immutable server-written `workspaces/{wsId}/audit_logs` with live
/// embedded audit metadata (`createdBy/At`, `updatedBy/At`, `deletedBy/At`, `version`)
/// so the full audit history is visible both on Spark and with 2nd Gen Cloud Functions.
class AuditTrailScreen extends StatefulWidget {
  const AuditTrailScreen({
    super.key,
    required this.workspaceId,
  });

  final String workspaceId;

  @override
  State<AuditTrailScreen> createState() => _AuditTrailScreenState();
}

class _AuditTrailScreenState extends State<AuditTrailScreen> {
  StreamSubscription<List<AuditEntryEntity>>? _serverSub;
  List<AuditEntryEntity> _serverEntries = const <AuditEntryEntity>[];
  List<AuditEntryEntity> _embeddedEntries = const <AuditEntryEntity>[];
  String _selectedCollection = 'all';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAuditData();
  }

  Future<void> _loadAuditData() async {
    final repo = context.read<AttentionCenterRepository>();
    _serverSub = repo.watchServerAuditLogs(widget.workspaceId).listen(
      (entries) {
        if (mounted) {
          setState(() => _serverEntries = entries);
        }
      },
      onError: (_) {},
    );

    try {
      final embedded =
          await repo.loadEmbeddedAuditEntries(widget.workspaceId);
      if (mounted) {
        setState(() {
          _embeddedEntries = embedded;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _serverSub?.cancel();
    super.dispose();
  }

  List<AuditEntryEntity> get _combinedEntries {
    final merged = <AuditEntryEntity>[..._serverEntries, ..._embeddedEntries];
    merged.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (_selectedCollection == 'all') return merged;
    return merged
        .where((e) => e.entityCollection == _selectedCollection)
        .toList(growable: false);
  }

  String _resolveActor(String uid, List<WorkspaceMemberEntity> members) {
    for (final m in members) {
      if (m.uid == uid) return m.displayName;
    }
    if (uid == 'system') return 'System';
    return uid.length > 10 ? '${uid.substring(0, 10)}…' : uid;
  }

  Color _opColor(ThemeData theme, AuditOperation op) {
    return switch (op) {
      AuditOperation.create => Colors.green.shade700,
      AuditOperation.update => theme.colorScheme.primary,
      AuditOperation.softDelete => theme.colorScheme.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final members = context.watch<WorkspacesBloc>().state.members;
    final entries = _combinedEntries;

    final filters = <(String, String)>[
      ('all', l10n.auditFilterAll),
      ('notes', l10n.auditFilterNotes),
      ('budgets', l10n.auditFilterBudgets),
      ('expenses', l10n.auditFilterExpenses),
      ('scores', l10n.auditFilterScores),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.auditTrailTitle),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: filters.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(item.$2),
                    selected: _selectedCollection == item.$1,
                    onSelected: (_) =>
                        setState(() => _selectedCollection = item.$1),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : entries.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l10n.auditTrailEmptyState,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: entries.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          final opColor = _opColor(theme, entry.operation);
                          final actor = _resolveActor(entry.performedBy, members);
                          final timeLabel = entry.timestamp
                              .toLocal()
                              .toString()
                              .split('.')
                              .first;

                          return Card(
                            margin: EdgeInsets.zero,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: opColor.withValues(alpha: 0.14),
                                child: Icon(
                                  switch (entry.operation) {
                                    AuditOperation.create => Icons.add_circle_outline,
                                    AuditOperation.update => Icons.edit_outlined,
                                    AuditOperation.softDelete =>
                                      Icons.delete_sweep_outlined,
                                  },
                                  color: opColor,
                                ),
                              ),
                              title: Text(
                                entry.summary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 2),
                                  Text(
                                    '$actor • ${entry.entityCollection} • $timeLabel',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: opColor.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          entry.operation.firestoreValue,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: opColor,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      if (entry.version != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme
                                                .surfaceContainerHighest,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            'v${entry.version}',
                                            style: theme.textTheme.labelSmall,
                                          ),
                                        ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme
                                              .secondaryContainer,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          entry.isServerLedger
                                              ? l10n.auditTrailServerBadge
                                              : l10n.auditTrailEmbeddedBadge,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: theme.colorScheme
                                                .onSecondaryContainer,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

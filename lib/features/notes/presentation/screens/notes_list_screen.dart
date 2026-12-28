import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/core/services/sync_queue_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_bloc.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_event.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_state.dart';
import 'package:rideapp/features/notes/presentation/widgets/note_color_palette.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_state.dart';

class NotesListScreen extends StatefulWidget {
  const NotesListScreen({super.key});

  @override
  State<NotesListScreen> createState() => _NotesListScreenState();
}

class _NotesListScreenState extends State<NotesListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return BlocBuilder<WorkspacesBloc, WorkspacesState>(
      builder: (context, wsState) {
        final activeWorkspace = wsState.activeWorkspace;
        final canEdit =
            wsState.currentUserRole?.canEditContent ?? (activeWorkspace != null);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: theme.colorScheme.inversePrimary,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.notesTitle),
                if (activeWorkspace != null)
                  Text(
                    activeWorkspace.name,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            actions: [
              BlocBuilder<SyncQueueBloc, SyncQueueState>(
                builder: (context, syncState) {
                  final label = syncState.pendingCount > 0
                      ? l10n.syncPendingCount(syncState.pendingCount)
                      : (syncState.isOnline
                          ? l10n.syncStatusOnline
                          : l10n.syncStatusOffline);
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Chip(
                      key: const Key('notes_sync_status_chip'),
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(
                        syncState.isOnline
                            ? Icons.cloud_done_outlined
                            : Icons.cloud_off_outlined,
                        size: 16,
                      ),
                      label: Text(label, style: theme.textTheme.labelSmall),
                    ),
                  );
                },
              ),
            ],
          ),
          body: BlocConsumer<NotesBloc, NotesState>(
            listenWhen: (prev, curr) =>
                prev.errorMessage != curr.errorMessage ||
                prev.infoMessage != curr.infoMessage,
            listener: (context, state) {
              if (state.errorMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.errorMessage!),
                    backgroundColor: theme.colorScheme.error,
                  ),
                );
                context.read<NotesBloc>().add(const NotesFeedbackCleared());
              } else if (state.infoMessage == 'note_moved') {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.notesMovedSuccess)),
                );
                context.read<NotesBloc>().add(const NotesFeedbackCleared());
              }
            },
            builder: (context, state) {
              final pinned = state.pinnedNotes;
              final others = state.otherNotes;
              final tags = state.availableTags;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: TextField(
                      key: const Key('notes_search_field'),
                      controller: _searchController,
                      onChanged: (value) => context
                          .read<NotesBloc>()
                          .add(NotesSearchChanged(value)),
                      decoration: InputDecoration(
                        hintText: l10n.notesSearchPlaceholder,
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: state.searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  context
                                      .read<NotesBloc>()
                                      .add(const NotesSearchChanged(''));
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        FilterChip(
                          key: const Key('notes_archived_toggle'),
                          label: Text(
                            state.showArchived
                                ? l10n.notesArchivedFilter
                                : l10n.notesActiveFilter,
                          ),
                          selected: state.showArchived,
                          avatar: Icon(
                            state.showArchived
                                ? Icons.archive
                                : Icons.inbox_outlined,
                            size: 16,
                          ),
                          onSelected: (selected) => context
                              .read<NotesBloc>()
                              .add(NotesArchivedFilterToggled(selected)),
                        ),
                        const SizedBox(width: 8),
                        if (tags.isNotEmpty) ...[
                          ChoiceChip(
                            label: Text(l10n.notesAllTags),
                            selected: state.selectedTag == null,
                            onSelected: (_) => context
                                .read<NotesBloc>()
                                .add(const NotesTagFilterChanged(null)),
                          ),
                          const SizedBox(width: 8),
                          for (final tag in tags) ...[
                            ChoiceChip(
                              label: Text('#$tag'),
                              selected: state.selectedTag == tag,
                              onSelected: (selected) => context
                                  .read<NotesBloc>()
                                  .add(
                                    NotesTagFilterChanged(
                                      selected ? tag : null,
                                    ),
                                  ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: state.status == NotesStatus.loading &&
                            state.notes.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : (pinned.isEmpty && others.isEmpty)
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.note_alt_outlined,
                                        size: 56,
                                        color: theme.colorScheme.primary,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        l10n.notesEmptyState,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.bodyLarge,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : ListView(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 8, 16, 88),
                                children: [
                                  if (pinned.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 8,
                                        left: 4,
                                      ),
                                      child: Text(
                                        l10n.notesPinnedSection,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    ...pinned.map(
                                      (note) => _NoteCard(
                                        note: note,
                                        canEdit: canEdit,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  if (others.isNotEmpty) ...[
                                    if (pinned.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                          left: 4,
                                        ),
                                        child: Text(
                                          l10n.notesOthersSection,
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ...others.map(
                                      (note) => _NoteCard(
                                        note: note,
                                        canEdit: canEdit,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                  ),
                ],
              );
            },
          ),
          floatingActionButton: (activeWorkspace != null && canEdit)
              ? FloatingActionButton.extended(
                  key: const Key('notes_create_fab'),
                  onPressed: () => context.push(
                    '/workspaces/${activeWorkspace.id}/notes/new',
                  ),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.notesNewAction),
                )
              : null,
        );
      },
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.canEdit,
  });

  final NoteEntity note;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uid = context.read<AuthBloc>().state.session?.uid;
    final tint = NoteColorPalette.resolve(context, note.colorIndex);

    return Card(
      color: tint,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        key: Key('note_card_${note.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push(
          '/workspaces/${note.workspaceId}/notes/${note.id}',
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      note.title.isEmpty ? '(Untitled)' : note.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (note.isPinned)
                    Icon(
                      Icons.push_pin,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                ],
              ),
              if (note.isChecklist && note.checklistItems.isNotEmpty) ...[
                const SizedBox(height: 8),
                ...note.checklistItems.take(4).map(
                      (item) => InkWell(
                        onTap: (canEdit && uid != null)
                            ? () => context.read<NotesBloc>().add(
                                  NoteChecklistItemToggled(
                                    note: note,
                                    itemId: item.id,
                                    actorUid: uid,
                                  ),
                                )
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Icon(
                                item.isDone
                                    ? Icons.check_box
                                    : Icons.check_box_outline_blank,
                                size: 18,
                                color: item.isDone
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    decoration: item.isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ] else if (note.content.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  note.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (note.tags.isNotEmpty ||
                  note.reminderAt != null ||
                  note.isChecklist) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (note.isChecklist)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.checklist, size: 14),
                        label: Text(
                          '${note.completedChecklistCount}/${note.checklistItems.length}',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    if (note.reminderAt != null)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.alarm, size: 14),
                        label: Text(
                          DateFormat.MMMd().add_jm().format(note.reminderAt!),
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    ...note.tags.map(
                      (tag) => Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text('#$tag', style: theme.textTheme.labelSmall),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

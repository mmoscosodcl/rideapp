import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/cubit/locale_cubit.dart';
import 'package:rideapp/features/notes/domain/entities/checklist_item.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';
import 'package:rideapp/features/notes/domain/repositories/voice_input_service.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_bloc.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_event.dart';
import 'package:rideapp/features/notes/presentation/widgets/note_color_palette.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    required this.workspaceId,
    this.noteId,
  });

  final String workspaceId;
  final String? noteId;

  bool get isNew => noteId == null || noteId == 'new';

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _newChecklistItemController = TextEditingController();
  final _newTagController = TextEditingController();

  NoteEntity? _existingNote;
  bool _isChecklist = false;
  List<ChecklistItem> _checklistItems = <ChecklistItem>[];
  int _colorIndex = 0;
  List<String> _tags = <String>[];
  bool _isPinned = false;
  bool _isArchived = false;
  DateTime? _reminderAt;

  bool _isListeningVoice = false;
  String _voiceBaseContent = '';
  int _checklistIdCounter = 0;

  @override
  void initState() {
    super.initState();
    if (!widget.isNew) {
      final notes = context.read<NotesBloc>().state.notes;
      final match = notes.where((n) => n.id == widget.noteId).firstOrNull;
      if (match != null) {
        _existingNote = match;
        _titleController.text = match.title;
        _contentController.text = match.content;
        _isChecklist = match.isChecklist;
        _checklistItems = List<ChecklistItem>.from(match.checklistItems);
        _colorIndex = match.colorIndex;
        _tags = List<String>.from(match.tags);
        _isPinned = match.isPinned;
        _isArchived = match.isArchived;
        _reminderAt = match.reminderAt;
      }
    }
  }

  @override
  void dispose() {
    if (_isListeningVoice) {
      context.read<VoiceInputService>().stopAndPurge();
    }
    _titleController.dispose();
    _contentController.dispose();
    _newChecklistItemController.dispose();
    _newTagController.dispose();
    super.dispose();
  }

  Future<void> _toggleVoiceInput() async {
    final l10n = AppLocalizations.of(context);
    final voiceService = context.read<VoiceInputService>();

    if (_isListeningVoice) {
      await voiceService.stopAndPurge();
      if (mounted) setState(() => _isListeningVoice = false);
      return;
    }

    final languageCode = context.read<LocaleCubit>().state.languageCode;
    _voiceBaseContent = _contentController.text.trimRight();
    setState(() => _isListeningVoice = true);

    await voiceService.startListening(
      languageCode: languageCode,
      onResult: (words, isFinal) {
        if (!mounted) return;
        if (_isChecklist) {
          if (isFinal && words.trim().isNotEmpty) {
            setState(() {
              _checklistIdCounter++;
              _checklistItems.add(
                ChecklistItem(
                  id: 'item_${DateTime.now().millisecondsSinceEpoch}_$_checklistIdCounter',
                  text: words.trim(),
                ),
              );
              _isListeningVoice = false;
            });
          }
        } else {
          final merged = _voiceBaseContent.isEmpty
              ? words
              : '$_voiceBaseContent $words';
          setState(() {
            _contentController.text = merged;
            _contentController.selection = TextSelection.fromPosition(
              TextPosition(offset: _contentController.text.length),
            );
            if (isFinal) _isListeningVoice = false;
          });
        }
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _isListeningVoice = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.voiceUnavailable)),
        );
      },
    );
  }

  void _addChecklistItem() {
    final text = _newChecklistItemController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _checklistIdCounter++;
      _checklistItems.add(
        ChecklistItem(
          id: 'item_${DateTime.now().millisecondsSinceEpoch}_$_checklistIdCounter',
          text: text,
        ),
      );
      _newChecklistItemController.clear();
    });
  }

  void _addTag() {
    final raw = _newTagController.text.trim().replaceFirst('#', '');
    if (raw.isEmpty || _tags.contains(raw)) return;
    setState(() {
      _tags.add(raw);
      _newTagController.clear();
    });
  }

  Future<void> _pickReminder() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _reminderAt ?? now.add(const Duration(hours: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _reminderAt ?? now.add(const Duration(hours: 1)),
      ),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _reminderAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  void _saveNote() {
    final uid = context.read<AuthBloc>().state.session?.uid;
    if (uid == null) return;

    // Include any pending checklist text typed before tapping Save.
    if (_isChecklist && _newChecklistItemController.text.trim().isNotEmpty) {
      _addChecklistItem();
    }

    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (_existingNote == null) {
      context.read<NotesBloc>().add(
            NoteCreateRequested(
              workspaceId: widget.workspaceId,
              actorUid: uid,
              title: title,
              content: content,
              isChecklist: _isChecklist,
              checklistItems: _checklistItems,
              colorIndex: _colorIndex,
              tags: _tags,
              isPinned: _isPinned,
              reminderAt: _reminderAt,
            ),
          );
    } else {
      final updated = _existingNote!.copyWith(
        title: title,
        content: content,
        isChecklist: _isChecklist,
        checklistItems: _checklistItems,
        colorIndex: _colorIndex,
        tags: _tags,
        isPinned: _isPinned,
        isArchived: _isArchived,
        reminderAt: _reminderAt,
        clearReminderAt: _reminderAt == null,
      );
      context.read<NotesBloc>().add(
            NoteUpdateRequested(note: updated, actorUid: uid),
          );
    }

    Navigator.of(context).pop();
  }

  Future<void> _showMoveWorkspaceDialog() async {
    final existing = _existingNote;
    final uid = context.read<AuthBloc>().state.session?.uid;
    if (existing == null || uid == null) return;

    final l10n = AppLocalizations.of(context);
    final workspaces = context
        .read<WorkspacesBloc>()
        .state
        .workspaces
        .where((w) => w.id != existing.workspaceId)
        .toList();
    if (workspaces.isEmpty) return;

    final targetId = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.notesMoveWorkspace),
        children: workspaces
            .map(
              (ws) => SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, ws.id),
                child: ListTile(
                  leading: const Icon(Icons.workspaces_outline),
                  title: Text(ws.name),
                  subtitle: Text('${ws.type.firestoreValue} • ${ws.baseCurrency}'),
                ),
              ),
            )
            .toList(),
      ),
    );

    if (targetId != null && mounted) {
      context.read<NotesBloc>().add(
            NoteMoveToWorkspaceRequested(
              note: existing,
              targetWorkspaceId: targetId,
              actorUid: uid,
            ),
          );
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmSoftDelete() async {
    final existing = _existingNote;
    final uid = context.read<AuthBloc>().state.session?.uid;
    if (existing == null || uid == null) return;

    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.commonDelete),
        content: Text(l10n.notesSoftDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<NotesBloc>().add(
            NoteSoftDeleteRequested(note: existing, actorUid: uid),
          );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bgTint = NoteColorPalette.resolve(context, _colorIndex);
    final otherWorkspacesCount = context
        .watch<WorkspacesBloc>()
        .state
        .workspaces
        .where((w) => w.id != widget.workspaceId)
        .length;

    return Scaffold(
      backgroundColor: bgTint,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.inversePrimary,
        title: Text(
          widget.isNew ? l10n.notesCreateTitle : l10n.notesEditTitle,
        ),
        actions: [
          IconButton(
            key: const Key('note_pin_button'),
            tooltip: l10n.notesPinTooltip,
            icon: Icon(_isPinned ? Icons.push_pin : Icons.push_pin_outlined),
            onPressed: () => setState(() => _isPinned = !_isPinned),
          ),
          IconButton(
            key: const Key('note_voice_button'),
            tooltip: _isListeningVoice
                ? l10n.voiceStopTooltip
                : l10n.voiceStartTooltip,
            icon: Icon(
              _isListeningVoice ? Icons.mic : Icons.mic_none,
              color: _isListeningVoice ? theme.colorScheme.error : null,
            ),
            onPressed: _toggleVoiceInput,
          ),
          if (!widget.isNew) ...[
            IconButton(
              key: const Key('note_archive_button'),
              tooltip: l10n.notesArchiveTooltip,
              icon: Icon(
                _isArchived ? Icons.unarchive : Icons.archive_outlined,
              ),
              onPressed: () => setState(() => _isArchived = !_isArchived),
            ),
            PopupMenuButton<String>(
              key: const Key('note_more_menu'),
              onSelected: (value) {
                if (value == 'move') {
                  _showMoveWorkspaceDialog();
                } else if (value == 'delete') {
                  _confirmSoftDelete();
                }
              },
              itemBuilder: (context) => [
                if (otherWorkspacesCount > 0)
                  PopupMenuItem<String>(
                    value: 'move',
                    child: ListTile(
                      dense: true,
                      leading: const Icon(Icons.drive_file_move_outline),
                      title: Text(l10n.notesMoveWorkspace),
                    ),
                  ),
                PopupMenuItem<String>(
                  value: 'delete',
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.delete_outline,
                      color: theme.colorScheme.error,
                    ),
                    title: Text(
                      l10n.commonDelete,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ),
              ],
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              key: const Key('note_save_button'),
              onPressed: _saveNote,
              child: Text(l10n.commonSave),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_isListeningVoice)
            Card(
              key: const Key('voice_listening_banner'),
              color: theme.colorScheme.errorContainer,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: Icon(
                  Icons.graphic_eq,
                  color: theme.colorScheme.onErrorContainer,
                ),
                title: Text(
                  l10n.voiceListening,
                  style: TextStyle(
                    color: theme.colorScheme.onErrorContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  l10n.voicePrivacyHint,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.stop_circle_outlined),
                  onPressed: _toggleVoiceInput,
                ),
              ),
            ),
          SegmentedButton<bool>(
            key: const Key('note_mode_segmented'),
            segments: [
              ButtonSegment<bool>(
                value: false,
                label: Text(l10n.notesModeText),
                icon: const Icon(Icons.notes),
              ),
              ButtonSegment<bool>(
                value: true,
                label: Text(l10n.notesModeChecklist),
                icon: const Icon(Icons.checklist),
              ),
            ],
            selected: <bool>{_isChecklist},
            onSelectionChanged: (sel) =>
                setState(() => _isChecklist = sel.first),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('note_title_input'),
            controller: _titleController,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              labelText: l10n.notesTitleLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (!_isChecklist)
            TextField(
              key: const Key('note_content_input'),
              controller: _contentController,
              maxLines: 8,
              minLines: 5,
              decoration: InputDecoration(
                labelText: l10n.notesContentLabel,
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
            )
          else ...[
            if (_checklistItems.isNotEmpty)
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _checklistItems.length,
                onReorderItem: (oldIndex, newIndex) {
                  setState(() {
                    final moved = _checklistItems.removeAt(oldIndex);
                    _checklistItems.insert(newIndex, moved);
                  });
                },
                itemBuilder: (context, index) {
                  final item = _checklistItems[index];
                  return Card(
                    key: ValueKey(item.id),
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      dense: true,
                      leading: Checkbox(
                        value: item.isDone,
                        onChanged: (checked) {
                          setState(() {
                            _checklistItems[index] =
                                item.copyWith(isDone: checked ?? false);
                          });
                        },
                      ),
                      title: Text(
                        item.text,
                        style: TextStyle(
                          decoration:
                              item.isDone ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () =>
                                setState(() => _checklistItems.removeAt(index)),
                          ),
                          const Icon(Icons.drag_handle),
                        ],
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('checklist_new_item_input'),
                    controller: _newChecklistItemController,
                    onSubmitted: (_) => _addChecklistItem(),
                    decoration: InputDecoration(
                      hintText: l10n.notesChecklistAddHint,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: const Key('checklist_add_item_button'),
                  onPressed: _addChecklistItem,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.commonAdd),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Text(
            l10n.notesColorLabel,
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: List<Widget>.generate(
              NoteColorPalette.lightTints.length,
              (index) {
                final color = NoteColorPalette.resolve(context, index);
                final selected = _colorIndex == index;
                return InkWell(
                  key: Key('note_color_$index'),
                  onTap: () => setState(() => _colorIndex = index),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outline,
                        width: selected ? 2.5 : 1,
                      ),
                    ),
                    child: selected
                        ? Icon(
                            Icons.check,
                            size: 18,
                            color: theme.colorScheme.primary,
                          )
                        : null,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('note_tag_input'),
                  controller: _newTagController,
                  onSubmitted: (_) => _addTag(),
                  decoration: InputDecoration(
                    hintText: l10n.notesTagHint,
                    prefixIcon: const Icon(Icons.tag),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                key: const Key('note_tag_add_button'),
                onPressed: _addTag,
                child: Text(l10n.commonAdd),
              ),
            ],
          ),
          if (_tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: _tags
                  .map(
                    (tag) => InputChip(
                      label: Text('#$tag'),
                      onDeleted: () => setState(() => _tags.remove(tag)),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              key: const Key('note_reminder_tile'),
              leading: const Icon(Icons.alarm),
              title: Text(l10n.notesReminderLabel),
              subtitle: Text(
                _reminderAt != null
                    ? DateFormat.yMMMd().add_jm().format(_reminderAt!)
                    : l10n.notesReminderNone,
              ),
              trailing: _reminderAt != null
                  ? IconButton(
                      tooltip: l10n.notesReminderClear,
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _reminderAt = null),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: _pickReminder,
            ),
          ),
        ],
      ),
    );
  }
}

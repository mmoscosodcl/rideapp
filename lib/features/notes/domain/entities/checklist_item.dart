import 'package:equatable/equatable.dart';

/// Single task inside a checklist note (`workspaces/{wsId}/notes/{noteId}.checklistItems`).
class ChecklistItem extends Equatable {
  const ChecklistItem({
    required this.id,
    required this.text,
    this.isDone = false,
  });

  final String id;
  final String text;
  final bool isDone;

  factory ChecklistItem.fromMap(Map<String, dynamic> map) {
    return ChecklistItem(
      id: (map['id'] as String?) ?? '',
      text: (map['text'] as String?) ?? '',
      isDone: map['isDone'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'text': text,
      'isDone': isDone,
    };
  }

  ChecklistItem copyWith({
    String? text,
    bool? isDone,
  }) {
    return ChecklistItem(
      id: id,
      text: text ?? this.text,
      isDone: isDone ?? this.isDone,
    );
  }

  @override
  List<Object?> get props => [id, text, isDone];
}

import 'package:equatable/equatable.dart';

/// Workspace types defined in Blueprint Section 2.A.
enum WorkspaceType {
  personal('personal'),
  family('family'),
  group('group');

  const WorkspaceType(this.firestoreValue);

  final String firestoreValue;

  static WorkspaceType fromString(String? value) {
    return WorkspaceType.values.firstWhere(
      (t) => t.firestoreValue == value,
      orElse: () => WorkspaceType.personal,
    );
  }
}

/// Domain entity representing `workspaces/{wsId}` from Blueprint Section 3.
class WorkspaceEntity extends Equatable {
  const WorkspaceEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.ownerId,
    required this.memberIds,
    required this.baseCurrency,
    this.activeEditors = const <String, DateTime>{},
    required this.createdBy,
    this.createdAt,
    required this.updatedBy,
    this.updatedAt,
    this.deletedBy,
    this.deletedAt,
    this.isDeleted = false,
    this.version = 1,
  });

  final String id;
  final String name;
  final WorkspaceType type;
  final String ownerId;
  final List<String> memberIds;
  final String baseCurrency;
  final Map<String, DateTime> activeEditors;
  final String createdBy;
  final DateTime? createdAt;
  final String updatedBy;
  final DateTime? updatedAt;
  final String? deletedBy;
  final DateTime? deletedAt;
  final bool isDeleted;
  final int version;

  /// Returns UIDs whose heartbeat occurred within [window] of [now].
  List<String> onlineEditorUids({
    DateTime? now,
    Duration window = const Duration(minutes: 5),
  }) {
    final reference = now ?? DateTime.now();
    return activeEditors.entries
        .where((entry) => reference.difference(entry.value).abs() <= window)
        .map((entry) => entry.key)
        .toList(growable: false);
  }

  WorkspaceEntity copyWith({
    String? name,
    WorkspaceType? type,
    List<String>? memberIds,
    String? baseCurrency,
    Map<String, DateTime>? activeEditors,
    String? updatedBy,
    DateTime? updatedAt,
    String? deletedBy,
    DateTime? deletedAt,
    bool? isDeleted,
    int? version,
  }) {
    return WorkspaceEntity(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      ownerId: ownerId,
      memberIds: memberIds ?? this.memberIds,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      activeEditors: activeEditors ?? this.activeEditors,
      createdBy: createdBy,
      createdAt: createdAt,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedBy: deletedBy ?? this.deletedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      version: version ?? this.version,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        ownerId,
        memberIds,
        baseCurrency,
        activeEditors,
        createdBy,
        createdAt,
        updatedBy,
        updatedAt,
        deletedBy,
        deletedAt,
        isDeleted,
        version,
      ];
}

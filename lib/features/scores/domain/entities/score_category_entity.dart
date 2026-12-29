import 'package:equatable/equatable.dart';

/// Supported scoring styles for "Score Everything" (Sprint 8).
enum ScoringMode {
  rubric('rubric'),
  likert('likert'),
  binary('binary');

  const ScoringMode(this.firestoreValue);

  final String firestoreValue;

  static ScoringMode fromString(String? value) {
    final normalized = value?.toLowerCase().trim();
    return ScoringMode.values.firstWhere(
      (mode) => mode.firestoreValue == normalized,
      orElse: () => ScoringMode.rubric,
    );
  }
}

/// Built-in or user-created score category persisted in
/// `workspaces/{wsId}/categories/{categoryId}` with `type: 'score'`.
class ScoreCategoryEntity extends Equatable {
  const ScoreCategoryEntity({
    required this.id,
    this.workspaceId,
    required this.name,
    this.icon = 'category',
    this.colorHex = '#475569',
    this.defaultScoringMode = ScoringMode.likert,
    this.isBuiltIn = false,
    this.sortOrder = 0,
    this.createdBy,
    this.createdAt,
    this.isDeleted = false,
  });

  final String id;
  final String? workspaceId;
  final String name;
  final String icon;
  final String colorHex;
  final ScoringMode defaultScoringMode;
  final bool isBuiltIn;
  final int sortOrder;
  final String? createdBy;
  final DateTime? createdAt;
  final bool isDeleted;

  static const String placeId = 'place';
  static const String foodId = 'food';
  static const String drinkId = 'drink';
  static const String productId = 'product';
  static const String bookId = 'book';
  static const String otherId = 'other';

  static const List<ScoreCategoryEntity> builtInCategories =
      <ScoreCategoryEntity>[
    ScoreCategoryEntity(
      id: placeId,
      name: 'Place',
      icon: 'place',
      colorHex: '#2563EB',
      defaultScoringMode: ScoringMode.rubric,
      isBuiltIn: true,
      sortOrder: 0,
    ),
    ScoreCategoryEntity(
      id: foodId,
      name: 'Food',
      icon: 'restaurant',
      colorHex: '#EA580C',
      defaultScoringMode: ScoringMode.likert,
      isBuiltIn: true,
      sortOrder: 1,
    ),
    ScoreCategoryEntity(
      id: drinkId,
      name: 'Drink',
      icon: 'local_bar',
      colorHex: '#9333EA',
      defaultScoringMode: ScoringMode.likert,
      isBuiltIn: true,
      sortOrder: 2,
    ),
    ScoreCategoryEntity(
      id: productId,
      name: 'Product',
      icon: 'shopping_bag',
      colorHex: '#0D9488',
      defaultScoringMode: ScoringMode.likert,
      isBuiltIn: true,
      sortOrder: 3,
    ),
    ScoreCategoryEntity(
      id: bookId,
      name: 'Book',
      icon: 'menu_book',
      colorHex: '#CA8A04',
      defaultScoringMode: ScoringMode.likert,
      isBuiltIn: true,
      sortOrder: 4,
    ),
    ScoreCategoryEntity(
      id: otherId,
      name: 'Other',
      icon: 'category',
      colorHex: '#475569',
      defaultScoringMode: ScoringMode.likert,
      isBuiltIn: true,
      sortOrder: 5,
    ),
  ];

  static const List<String> selectableIconKeys = <String>[
    'category',
    'coffee',
    'podcasts',
    'movie',
    'music_note',
    'sports_esports',
    'directions_bike',
    'fitness_center',
    'hotel',
    'place',
    'restaurant',
    'local_bar',
    'shopping_bag',
    'menu_book',
    'star',
  ];

  static const List<String> selectableColorHexes = <String>[
    '#2563EB',
    '#EA580C',
    '#9333EA',
    '#0D9488',
    '#CA8A04',
    '#E11D48',
    '#16A34A',
    '#475569',
  ];

  static ScoreCategoryEntity? findBuiltInById(String id) {
    final normalized = id.toLowerCase().trim();
    for (final cat in builtInCategories) {
      if (cat.id == normalized) return cat;
    }
    return null;
  }

  static List<ScoreCategoryEntity> mergeWithCustom(
    List<ScoreCategoryEntity> customCategories,
  ) {
    final byId = <String, ScoreCategoryEntity>{
      for (final builtIn in builtInCategories) builtIn.id: builtIn,
    };
    final activeCustom = customCategories.where((c) => !c.isDeleted).toList()
      ..sort((a, b) {
        final orderCmp = a.sortOrder.compareTo(b.sortOrder);
        if (orderCmp != 0) return orderCmp;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    for (final custom in activeCustom) {
      byId[custom.id] = custom;
    }
    return byId.values.toList(growable: false);
  }

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        name,
        icon,
        colorHex,
        defaultScoringMode,
        isBuiltIn,
        sortOrder,
        createdBy,
        createdAt,
        isDeleted,
      ];
}

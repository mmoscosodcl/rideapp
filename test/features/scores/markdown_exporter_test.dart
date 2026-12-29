import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/services/score_markdown_exporter.dart';

void main() {
  group('ScoreMarkdownExporter', () {
    test('exports title, weighted breakdown, location, review, and public link', () {
      final score = ScoreEntity(
        id: 'sc-101',
        workspaceId: 'ws-andes',
        title: 'Cajón del Maipo Climb',
        overallScore: 9.2,
        ratings: const {'route_quality': 9.5, 'scenery': 9.0},
        weights: const {'route_quality': 2.0, 'scenery': 1.5},
        review: 'Crisp mountain asphalt and incredible snow peaks.',
        visibility: ScoreVisibility.public,
        location: SpatialMetadata(
          lat: -33.64,
          lng: -70.35,
          timestampUtc: DateTime.utc(2026, 12, 28, 13, 0),
          addressText: 'San José de Maipo, RM, Chile',
          privacy: GpsPrivacy.cityOnly,
        ),
        authorDisplayName: 'Manuel Rider',
        createdBy: 'u1',
        updatedBy: 'u1',
      );

      final md = ScoreMarkdownExporter.export(score);
      expect(md, contains('# Cajón del Maipo Climb'));
      expect(md, contains('9.2 / 10.0'));
      expect(md, contains('**Route Quality** (2.0x): 9.5 / 10.0'));
      expect(md, contains('San José de Maipo, RM, Chile'));
      expect(md, contains('> Crisp mountain asphalt'));
      expect(md, contains('https://rideapp-mmoscoso.web.app/s/sc-101'));
      expect(md, contains('_Shared via rideapp_'));
    });

    test('omits location when privacy is stripped and omits public URL when private', () {
      final score = ScoreEntity(
        id: 'sc-priv',
        workspaceId: 'ws-1',
        title: 'Secret Gravel Loop',
        overallScore: 8.5,
        ratings: const {'route_quality': 8.5},
        visibility: ScoreVisibility.private,
        location: SpatialMetadata(
          timestampUtc: DateTime.utc(2026, 12, 28, 13, 0),
          privacy: GpsPrivacy.stripped,
        ),
        createdBy: 'u1',
        updatedBy: 'u1',
      );

      final md = ScoreMarkdownExporter.export(score);
      expect(md, isNot(contains('**Location:**')));
      expect(md, isNot(contains('/s/sc-priv')));
    });

    test('exports 5-point Likert score cleanly without rubric breakdown', () {
      const score = ScoreEntity(
        id: 'sc-drink',
        workspaceId: 'ws-andes',
        title: 'Ethiopian Pour-Over',
        categoryId: ScoreCategoryEntity.drinkId,
        categoryLabel: 'Drink',
        categoryIcon: 'local_bar',
        scoringMode: ScoringMode.likert,
        likertValue: 4,
        overallScore: 8.0,
        ratings: {'likert': 8.0},
        weights: {'likert': 1.0},
        review: 'Bright jasmine notes and silky finish.',
        visibility: ScoreVisibility.public,
        authorDisplayName: 'Manuel Rider',
        createdBy: 'u1',
        updatedBy: 'u1',
      );

      final md = ScoreMarkdownExporter.export(score);
      expect(md, contains('# Ethiopian Pour-Over'));
      expect(md, contains('**Category:** Drink'));
      expect(md, contains('**Rating:** ★★★★☆ 4 / 5 — Very Good'));
      expect(md, isNot(contains('## Category Breakdown')));
    });

    test('exports Like / Dislike verdict with user-created custom category name', () {
      const liked = ScoreEntity(
        id: 'sc-pod',
        workspaceId: 'ws-andes',
        title: 'Acquired Podcast — TSMC Episode',
        categoryId: 'custom_podcast_1',
        categoryLabel: 'Podcast',
        categoryIcon: 'podcasts',
        scoringMode: ScoringMode.binary,
        isLiked: true,
        overallScore: 10.0,
        ratings: {'reaction': 10.0},
        weights: {'reaction': 1.0},
        visibility: ScoreVisibility.group,
        authorDisplayName: 'Manuel Rider',
        createdBy: 'u1',
        updatedBy: 'u1',
      );

      final disliked = ScoreEntity(
        id: 'sc-pod-2',
        workspaceId: 'ws-andes',
        title: 'Boring Ad-Heavy Show',
        categoryId: 'custom_podcast_1',
        categoryLabel: 'Podcast',
        categoryIcon: 'podcasts',
        scoringMode: ScoringMode.binary,
        isLiked: false,
        overallScore: 1.0,
        ratings: {'reaction': 1.0},
        weights: {'reaction': 1.0},
        visibility: ScoreVisibility.private,
        authorDisplayName: 'Manuel Rider',
        createdBy: 'u1',
        updatedBy: 'u1',
      );

      final likedMd = ScoreMarkdownExporter.export(liked);
      expect(likedMd, contains('**Category:** Podcast'));
      expect(likedMd, contains('**Verdict:** 👍 Liked'));
      expect(likedMd, isNot(contains('## Category Breakdown')));

      final dislikedMd = ScoreMarkdownExporter.export(disliked);
      expect(dislikedMd, contains('**Category:** Podcast'));
      expect(dislikedMd, contains('**Verdict:** 👎 Disliked'));
    });
  });
}

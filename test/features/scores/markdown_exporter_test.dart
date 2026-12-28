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
  });
}

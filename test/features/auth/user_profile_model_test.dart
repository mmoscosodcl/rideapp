import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/features/auth/data/models/user_profile_model.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';

void main() {
  group('GpsPrivacy', () {
    test('parses valid values and falls back to cityOnly', () {
      expect(GpsPrivacy.fromString('exact'), GpsPrivacy.exact);
      expect(GpsPrivacy.fromString('cityOnly'), GpsPrivacy.cityOnly);
      expect(GpsPrivacy.fromString('stripped'), GpsPrivacy.stripped);
      expect(GpsPrivacy.fromString('unknown'), GpsPrivacy.cityOnly);
      expect(GpsPrivacy.fromString(null), GpsPrivacy.cityOnly);
    });
  });

  group('UserPreferences', () {
    test('provides safe defaults when map is null or invalid', () {
      final fromNull = UserPreferences.fromMap(null);
      expect(fromNull.locale, 'en');
      expect(fromNull.baseCurrency, 'USD');
      expect(fromNull.gpsPrivacyDefault, GpsPrivacy.cityOnly);

      final fromInvalid = UserPreferences.fromMap(<String, dynamic>{
        'locale': 'fr',
        'baseCurrency': 'invalid',
        'gpsPrivacyDefault': 'nope',
      });
      expect(fromInvalid.locale, 'en');
      expect(fromInvalid.baseCurrency, 'USD');
      expect(fromInvalid.gpsPrivacyDefault, GpsPrivacy.cityOnly);
    });

    test('round-trips valid preferences map', () {
      const prefs = UserPreferences(
        locale: 'es',
        baseCurrency: 'CLP',
        gpsPrivacyDefault: GpsPrivacy.stripped,
      );
      final map = prefs.toMap();
      expect(UserPreferences.fromMap(map), prefs);
    });
  });

  group('UserProfileModel', () {
    test('migrates pre-Sprint-1 document missing uid, preferences, and counts',
        () {
      final model = UserProfileModel.fromMap('uid-legacy', <String, dynamic>{
        'displayName': 'Manuel Rider',
        'email': 'rider.demo@rideapp.test',
      });

      expect(model.uid, 'uid-legacy');
      expect(model.displayName, 'Manuel Rider');
      expect(model.email, 'rider.demo@rideapp.test');
      expect(model.preferences, const UserPreferences());
      expect(model.followingCount, 0);
      expect(model.followersCount, 0);
      expect(model.fcmTokens, isEmpty);
    });

    test('toCreateFirestore includes all required Blueprint fields', () {
      const model = UserProfileModel(
        uid: 'uid-123',
        email: 'rider@rideapp.test',
        displayName: 'Rider One',
        preferences: UserPreferences(
          locale: 'es',
          baseCurrency: 'CLP',
          gpsPrivacyDefault: GpsPrivacy.exact,
        ),
      );

      final payload = model.toCreateFirestore();
      expect(payload['uid'], 'uid-123');
      expect(payload['email'], 'rider@rideapp.test');
      expect(payload['displayName'], 'Rider One');
      expect(payload['followingCount'], 0);
      expect(payload['followersCount'], 0);
      expect(payload['preferences'], <String, dynamic>{
        'locale': 'es',
        'baseCurrency': 'CLP',
        'gpsPrivacyDefault': 'exact',
      });
      expect(payload['createdAt'], isA<FieldValue>());
      expect(payload['updatedAt'], isA<FieldValue>());
    });
  });
}

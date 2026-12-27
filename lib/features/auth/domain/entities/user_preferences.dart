import 'package:equatable/equatable.dart';
import 'package:rideapp/core/constants/app_constants.dart';

/// Three-tier GPS redaction policy defined in Blueprint Section 2.E.
enum GpsPrivacy {
  exact('exact'),
  cityOnly('cityOnly'),
  stripped('stripped');

  const GpsPrivacy(this.firestoreValue);

  final String firestoreValue;

  static GpsPrivacy fromString(String? value) {
    return GpsPrivacy.values.firstWhere(
      (e) => e.firestoreValue == value,
      orElse: () => GpsPrivacy.cityOnly,
    );
  }
}

/// User-level preferences persisted under `users/{uid}.preferences`.
class UserPreferences extends Equatable {
  const UserPreferences({
    this.locale = AppConstants.defaultLocale,
    this.baseCurrency = AppConstants.defaultCurrency,
    this.gpsPrivacyDefault = GpsPrivacy.cityOnly,
  });

  final String locale;
  final String baseCurrency;
  final GpsPrivacy gpsPrivacyDefault;

  factory UserPreferences.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const UserPreferences();
    final rawLocale = map['locale'] as String?;
    final locale = AppConstants.supportedLocales.contains(rawLocale)
        ? rawLocale!
        : AppConstants.defaultLocale;
    final rawCurrency = (map['baseCurrency'] as String?)?.toUpperCase();
    final baseCurrency =
        rawCurrency != null && RegExp(r'^[A-Z]{3}$').hasMatch(rawCurrency)
            ? rawCurrency
            : AppConstants.defaultCurrency;
    return UserPreferences(
      locale: locale,
      baseCurrency: baseCurrency,
      gpsPrivacyDefault: GpsPrivacy.fromString(
        map['gpsPrivacyDefault'] as String?,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'locale': locale,
      'baseCurrency': baseCurrency,
      'gpsPrivacyDefault': gpsPrivacyDefault.firestoreValue,
    };
  }

  UserPreferences copyWith({
    String? locale,
    String? baseCurrency,
    GpsPrivacy? gpsPrivacyDefault,
  }) {
    return UserPreferences(
      locale: locale ?? this.locale,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      gpsPrivacyDefault: gpsPrivacyDefault ?? this.gpsPrivacyDefault,
    );
  }

  @override
  List<Object?> get props => [locale, baseCurrency, gpsPrivacyDefault];
}

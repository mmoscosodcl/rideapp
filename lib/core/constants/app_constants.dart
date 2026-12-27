/// Shared constants across rideapp modules.
class AppConstants {
  const AppConstants._();

  static const String appName = 'rideapp';
  static const List<String> supportedLocales = <String>['en', 'es'];
  static const List<String> supportedCurrencies = <String>[
    'USD',
    'CLP',
    'EUR',
    'ARS',
    'MXN',
    'BRL',
  ];
  static const String defaultLocale = 'en';
  static const String defaultCurrency = 'USD';
  static const String defaultGpsPrivacy = 'cityOnly';
  static const String preferencesBoxName = 'rideapp_preferences';
}

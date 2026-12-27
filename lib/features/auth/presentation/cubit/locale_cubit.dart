import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rideapp/core/constants/app_constants.dart';

/// Manages active runtime [Locale] (`en` or `es`) with optional Hive persistence.
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit({Box<dynamic>? preferencesBox})
      : _box = preferencesBox,
        super(_readInitialLocale(preferencesBox));

  final Box<dynamic>? _box;
  static const String _localeKey = 'locale';

  static Locale _readInitialLocale(Box<dynamic>? box) {
    final saved = box?.get(_localeKey) as String?;
    if (saved != null && AppConstants.supportedLocales.contains(saved)) {
      return Locale(saved);
    }
    return const Locale(AppConstants.defaultLocale);
  }

  Future<void> setLocaleCode(String languageCode) async {
    if (!AppConstants.supportedLocales.contains(languageCode)) return;
    if (state.languageCode == languageCode) return;
    await _box?.put(_localeKey, languageCode);
    emit(Locale(languageCode));
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(this._prefs)
      : super(Locale(_readInitialLocale(_prefs)));

  final SharedPreferences _prefs;

  static String _readInitialLocale(SharedPreferences prefs) {
    final saved = prefs.getString(AppConstants.prefLocaleKey);
    if (saved != null && AppConstants.supportedLocales.contains(saved)) {
      return saved;
    }
    return AppConstants.defaultLocaleCode; // Arabic default for new users
  }

  Future<void> setLocale(String languageCode) async {
    if (!AppConstants.supportedLocales.contains(languageCode)) return;
    if (state.languageCode == languageCode) return;
    await _prefs.setString(AppConstants.prefLocaleKey, languageCode);
    emit(Locale(languageCode));
  }

  void toggleLocale() {
    final next = state.languageCode == 'ar' ? 'en' : 'ar';
    setLocale(next);
  }
}

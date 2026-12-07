import 'package:pharmex/l10n/app_localizations.dart';

class AppValidators {
  const AppValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  static String? requiredField(String? value, AppLocalizations l10n) {
    if (value == null || value.trim().isEmpty) {
      return l10n.requiredField;
    }
    return null;
  }

  static String? email(String? value, AppLocalizations l10n) {
    if (value == null || value.trim().isEmpty) {
      return l10n.requiredField;
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return l10n.invalidEmail;
    }
    return null;
  }

  static String? password(String? value, AppLocalizations l10n) {
    if (value == null || value.isEmpty) {
      return l10n.requiredField;
    }
    if (value.length < 8) {
      return l10n.passwordTooShort;
    }
    return null;
  }

  static String? confirmPassword(
    String? value,
    String original,
    AppLocalizations l10n,
  ) {
    final base = password(value, l10n);
    if (base != null) return base;
    if (value != original) {
      return l10n.passwordsDoNotMatch;
    }
    return null;
  }

  static String? nonNegativeNumber(String? value, AppLocalizations l10n) {
    if (value == null || value.trim().isEmpty) {
      return l10n.requiredField;
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null) {
      return l10n.invalidNumber;
    }
    if (parsed < 0) {
      return l10n.mustBeNonNegative;
    }
    return null;
  }

  static String? positiveInt(String? value, AppLocalizations l10n) {
    if (value == null || value.trim().isEmpty) {
      return l10n.requiredField;
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null) {
      return l10n.invalidNumber;
    }
    if (parsed <= 0) {
      return l10n.mustBePositive;
    }
    return null;
  }
}

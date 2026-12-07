import 'package:intl/intl.dart';

class AppFormatters {
  const AppFormatters._();

  static String formatIqd(num amount, String localeCode) {
    final safeLocale = localeCode == 'ar' ? 'ar_IQ' : 'en_US';
    final formatter = NumberFormat.decimalPattern(safeLocale)
      ..maximumFractionDigits = 0;
    final formattedNum = formatter.format(amount.round());
    final suffix = localeCode == 'ar' ? 'د.ع' : 'IQD';
    return '$formattedNum $suffix';
  }

  static String formatNumber(num value, String localeCode, {int decimals = 0}) {
    final safeLocale = localeCode == 'ar' ? 'ar_IQ' : 'en_US';
    final formatter = NumberFormat.decimalPattern(safeLocale)
      ..maximumFractionDigits = decimals
      ..minimumFractionDigits = decimals;
    return formatter.format(value);
  }

  static String formatPercent(double ratio, String localeCode) {
    final safeLocale = localeCode == 'ar' ? 'ar_IQ' : 'en_US';
    return NumberFormat.percentPattern(safeLocale).format(ratio);
  }

  static String formatDate(DateTime date, String localeCode) {
    final safeLocale = localeCode == 'ar' ? 'ar' : 'en';
    return DateFormat.yMMMd(safeLocale).format(date.toLocal());
  }

  static String formatMonthYear(DateTime date, String localeCode) {
    final safeLocale = localeCode == 'ar' ? 'ar' : 'en';
    return DateFormat.yMMM(safeLocale).format(date.toLocal());
  }

  static String formatDateTime(DateTime dateTime, String localeCode) {
    final safeLocale = localeCode == 'ar' ? 'ar' : 'en';
    return DateFormat.yMMMd(safeLocale).add_Hm().format(dateTime.toLocal());
  }
}

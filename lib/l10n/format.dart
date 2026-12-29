import '../models/app_enums.dart';

final _thousandsGap = RegExp(r'\B(?=(\d{3})+(?!\d))');

/// Number with the language's separators: "44,1" / "44.1", "1.214.956" / "1,214,956".
String formatNumber(num v, AppLanguage lang, {int decimals = 0}) {
  final (thousands, decimal) = lang == AppLanguage.it ? ('.', ',') : (',', '.');
  final [whole, ...fraction] = v.toStringAsFixed(decimals).split('.');
  return [whole.replaceAll(_thousandsGap, thousands), ...fraction].join(decimal);
}

/// First letter in capitals: every visible line starts with one.
String capitalizeFirst(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

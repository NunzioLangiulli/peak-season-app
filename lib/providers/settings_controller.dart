import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seasonality_resolver.dart';
import '../models/app_enums.dart';
import '../models/notification_prefs.dart';

/// Global preferences: language, theme, climate zone, notifications.
/// Every change is saved immediately to `shared_preferences`.
class SettingsController extends ChangeNotifier {
  /// [systemLanguage]: language code of the phone (default: the system
  /// one), used only on the first launch.
  SettingsController(this._prefs, {String? systemLanguage}) {
    _onboardingSeen = _prefs.getBool(_kOnboardingSeen) ?? false;
    final savedLanguage = _prefs.getString(_kLanguage);
    if (savedLanguage == null && !_onboardingSeen) {
      // First launch: the phone's language (Italian, or English for any
      // other language). Saved, so it no longer follows the phone.
      _language = languageFor(systemLanguage ?? PlatformDispatcher.instance.locale.languageCode);
      _prefs.setString(_kLanguage, _language.name);
    } else {
      _language = AppLanguage.fromCode(savedLanguage);
    }
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == _prefs.getString(_kTheme),
      orElse: () => ThemeMode.system,
    );
    _zone = ClimaticZone.fromCode(_prefs.getString(_kZone));
    _area = ItalyMacroArea.fromCode(_prefs.getString(_kArea));
    _allowApproximate = _prefs.getBool(_kApprox) ?? true;
    _peakNotifMode = PeakNotifMode.fromName(_prefs.getString(_kPeakNotif));
    _shoppingListMode = ShoppingNotifListMode.fromName(_prefs.getString(_kShoppingListMode));
    _shoppingFullList = _prefs.getBool(_kShoppingFullList) ?? false;
    _shoppingShowOtherItems = _prefs.getBool(_kShoppingShowOtherItems) ?? true;
    _storageTipsAfterShopping = _prefs.getBool(PrefKeys.storageTipsAfterShopping) ?? true;
    _storageTipsDelay = _prefs.getInt(PrefKeys.storageTipsDelayMinutes) ?? 0;
    _frost = _prefs.getDouble(_kFrost) ?? 0.6;
    _palette = BackdropPalette.fromName(_prefs.getString(_kPalette));
    _customTop = _prefs.getInt(_kCustomTop) ?? defaultCustomTop;
    _customBottom = _prefs.getInt(_kCustomBottom) ?? defaultCustomBottom;
    // Climate zone screen after the tour, only on the first configuration:
    // whoever already used the app (tour seen or a zone saved) skips it,
    // also after an update. Saved at once, so closing the app between the
    // tour and this screen does not skip it.
    final setupDone = _prefs.getBool(_kClimateSetupDone);
    _climateSetupDone = setupDone ?? (_onboardingSeen || _prefs.containsKey(_kZone));
    if (setupDone == null) _prefs.setBool(_kClimateSetupDone, _climateSetupDone);
  }

  /// App language for a phone language code: Italian, otherwise English.
  static AppLanguage languageFor(String code) => code == 'it' ? AppLanguage.it : AppLanguage.en;

  /// Default colours of the custom palette (ARGB).
  static const defaultCustomTop = 0xFF66BB6A;
  static const defaultCustomBottom = 0xFF4DB6AC;

  static const _kLanguage = PrefKeys.language;
  static const _kTheme = 'themeMode';
  static const _kZone = 'climaticZone';
  static const _kArea = 'italyMacroArea';
  static const _kApprox = 'allowApproximateSeasonality';
  static const _kPeakNotif = 'peakNotifMode';
  static const _kShoppingListMode = 'shoppingNotifListMode';
  static const _kShoppingFullList = 'shoppingNotifFullList';
  static const _kShoppingShowOtherItems = 'shoppingNotifOtherItems';
  static const _kFrost = 'frostStrength';
  static const _kPalette = 'backdropPalette';
  static const _kCustomTop = 'backdropCustomTop';
  static const _kCustomBottom = 'backdropCustomBottom';
  static const _kOnboardingSeen = 'onboardingSeen';
  static const _kClimateSetupDone = 'climateSetupDone';

  final SharedPreferences _prefs;

  late AppLanguage _language;
  late ThemeMode _themeMode;
  late ClimaticZone _zone;
  late ItalyMacroArea _area;
  late bool _allowApproximate;
  late PeakNotifMode _peakNotifMode;
  late ShoppingNotifListMode _shoppingListMode;
  late bool _shoppingFullList;

  /// Free-text "Other Items" of the list shown in the shopping notification.
  late bool _shoppingShowOtherItems;
  late bool _storageTipsAfterShopping;
  late int _storageTipsDelay;
  late double _frost;
  late BackdropPalette _palette;
  late int _customTop;
  late int _customBottom;
  late bool _onboardingSeen;
  late bool _climateSetupDone;

  /// The climate zone has been confirmed on the screen after the tour.
  bool get climateSetupDone => _climateSetupDone;

  void setClimateSetupDone(bool v) {
    if (v == _climateSetupDone) return;
    _climateSetupDone = v;
    _prefs.setBool(_kClimateSetupDone, v);
    notifyListeners();
  }

  /// The welcome tour has been completed or skipped (shown at first launch).
  bool get onboardingSeen => _onboardingSeen;

  void setOnboardingSeen(bool v) {
    if (v == _onboardingSeen) return;
    _onboardingSeen = v;
    _prefs.setBool(_kOnboardingSeen, v);
    notifyListeners();
  }

  AppLanguage get language => _language;
  ThemeMode get themeMode => _themeMode;
  ClimaticZone get zone => _zone;
  ItalyMacroArea get area => _area;
  bool get allowApproximate => _allowApproximate;
  PeakNotifMode get peakNotifMode => _peakNotifMode;
  ShoppingNotifListMode get shoppingListMode => _shoppingListMode;

  /// Shopping notification with every product written out (no "+11").
  bool get shoppingFullList => _shoppingFullList;
  bool get shoppingShowOtherItems => _shoppingShowOtherItems;
  bool get storageTipsAfterShopping => _storageTipsAfterShopping;
  int get storageTipsDelay => _storageTipsDelay;

  /// Frosted-glass intensity, 0 (solid surfaces) - 1 (very transparent).
  double get frost => _frost;
  BackdropPalette get palette => _palette;

  /// Custom palette: base colour (top of the screen) and secondary colour
  /// (bottom), ARGB.
  int get customTop => _customTop;
  int get customBottom => _customBottom;

  Locale get locale => Locale(_language.name);

  SeasonalityResolver get resolver =>
      SeasonalityResolver(zone: _zone, area: _area, allowApproximate: _allowApproximate);

  void setLanguage(AppLanguage v) {
    if (v == _language) return;
    _language = v;
    _prefs.setString(_kLanguage, v.name);
    notifyListeners();
  }

  void setThemeMode(ThemeMode v) {
    if (v == _themeMode) return;
    _themeMode = v;
    _prefs.setString(_kTheme, v.name);
    notifyListeners();
  }

  void setZone(ClimaticZone v) {
    if (v == _zone) return;
    _zone = v;
    _prefs.setString(_kZone, v.code);
    notifyListeners();
  }

  void setArea(ItalyMacroArea v) {
    if (v == _area) return;
    _area = v;
    _prefs.setString(_kArea, v.code);
    notifyListeners();
  }

  void setAllowApproximate(bool v) {
    _allowApproximate = v;
    _prefs.setBool(_kApprox, v);
    notifyListeners();
  }

  void setPeakNotifMode(PeakNotifMode v) {
    _peakNotifMode = v;
    _prefs.setString(_kPeakNotif, v.name);
    notifyListeners();
  }

  void setShoppingListMode(ShoppingNotifListMode v) {
    _shoppingListMode = v;
    _prefs.setString(_kShoppingListMode, v.name);
    notifyListeners();
  }

  void setShoppingShowOtherItems(bool v) {
    _shoppingShowOtherItems = v;
    _prefs.setBool(_kShoppingShowOtherItems, v);
    notifyListeners();
  }

  void setShoppingFullList(bool v) {
    _shoppingFullList = v;
    _prefs.setBool(_kShoppingFullList, v);
    notifyListeners();
  }

  void setStorageTipsAfterShopping(bool v) {
    _storageTipsAfterShopping = v;
    _prefs.setBool(PrefKeys.storageTipsAfterShopping, v);
    notifyListeners();
  }

  void setStorageTipsDelay(int minutes) {
    _storageTipsDelay = minutes;
    _prefs.setInt(PrefKeys.storageTipsDelayMinutes, minutes);
    notifyListeners();
  }

  void setFrost(double v) {
    _frost = v.clamp(0, 1);
    _prefs.setDouble(_kFrost, _frost);
    notifyListeners();
  }

  void setPalette(BackdropPalette v) {
    _palette = v;
    _prefs.setString(_kPalette, v.name);
    notifyListeners();
  }

  void setCustomColors({int? top, int? bottom}) {
    if (top != null) _customTop = top;
    if (bottom != null) _customBottom = bottom;
    _prefs.setInt(_kCustomTop, _customTop);
    _prefs.setInt(_kCustomBottom, _customBottom);
    _palette = BackdropPalette.custom;
    _prefs.setString(_kPalette, _palette.name);
    notifyListeners();
  }
}

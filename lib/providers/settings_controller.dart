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

  void setClimateSetupDone(bool v) => _update(_climateSetupDone, v, () {
    _climateSetupDone = v;
    _prefs.setBool(_kClimateSetupDone, v);
  });

  /// The welcome tour has been completed or skipped (shown at first launch).
  bool get onboardingSeen => _onboardingSeen;

  void setOnboardingSeen(bool v) => _update(_onboardingSeen, v, () {
    _onboardingSeen = v;
    _prefs.setBool(_kOnboardingSeen, v);
  });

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

  void setLanguage(AppLanguage v) => _update(_language, v, () {
    _language = v;
    _prefs.setString(_kLanguage, v.name);
  });

  void setThemeMode(ThemeMode v) => _update(_themeMode, v, () {
    _themeMode = v;
    _prefs.setString(_kTheme, v.name);
  });

  void setZone(ClimaticZone v) => _update(_zone, v, () {
    _zone = v;
    _prefs.setString(_kZone, v.code);
  });

  void setArea(ItalyMacroArea v) => _update(_area, v, () {
    _area = v;
    _prefs.setString(_kArea, v.code);
  });

  void setAllowApproximate(bool v) => _update(_allowApproximate, v, () {
    _allowApproximate = v;
    _prefs.setBool(_kApprox, v);
  });

  void setPeakNotifMode(PeakNotifMode v) => _update(_peakNotifMode, v, () {
    _peakNotifMode = v;
    _prefs.setString(_kPeakNotif, v.name);
  });

  void setShoppingListMode(ShoppingNotifListMode v) => _update(_shoppingListMode, v, () {
    _shoppingListMode = v;
    _prefs.setString(_kShoppingListMode, v.name);
  });

  void setShoppingShowOtherItems(bool v) => _update(_shoppingShowOtherItems, v, () {
    _shoppingShowOtherItems = v;
    _prefs.setBool(_kShoppingShowOtherItems, v);
  });

  void setShoppingFullList(bool v) => _update(_shoppingFullList, v, () {
    _shoppingFullList = v;
    _prefs.setBool(_kShoppingFullList, v);
  });

  void setStorageTipsAfterShopping(bool v) => _update(_storageTipsAfterShopping, v, () {
    _storageTipsAfterShopping = v;
    _prefs.setBool(PrefKeys.storageTipsAfterShopping, v);
  });

  void setStorageTipsDelay(int minutes) => _update(_storageTipsDelay, minutes, () {
    _storageTipsDelay = minutes;
    _prefs.setInt(PrefKeys.storageTipsDelayMinutes, minutes);
  });

  void setFrost(double v) => _update(_frost, v.clamp(0.0, 1.0), () {
    _frost = v.clamp(0.0, 1.0);
    _prefs.setDouble(_kFrost, _frost);
  });

  void setPalette(BackdropPalette v) => _update(_palette, v, () {
    _palette = v;
    _prefs.setString(_kPalette, v.name);
  });

  /// Picks the custom palette too.
  void setCustomColors({int? top, int? bottom}) {
    final next = (top ?? _customTop, bottom ?? _customBottom, BackdropPalette.custom);
    _update((_customTop, _customBottom, _palette), next, () {
      _customTop = next.$1;
      _customBottom = next.$2;
      _palette = next.$3;
      _prefs.setInt(_kCustomTop, _customTop);
      _prefs.setInt(_kCustomBottom, _customBottom);
      _prefs.setString(_kPalette, _palette.name);
    });
  }

  /// Applies (and saves) a setting only if it really changes: every
  /// notification rebuilds the screens that use it.
  void _update<T>(T current, T next, VoidCallback apply) {
    if (next == current) return;
    apply();
    notifyListeners();
  }
}

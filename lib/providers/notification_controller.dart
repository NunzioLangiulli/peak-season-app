import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/food_repository.dart';
import '../l10n/strings.dart';
import '../models/notification_prefs.dart';
import '../notifications/live_activity.dart';
import '../notifications/notification_content.dart';
import '../notifications/notification_service.dart';
import 'app_navigation.dart';
import 'library_controller.dart';
import 'settings_controller.dart';

/// Connects the app state to notifications: shopping mode (on/off and
/// content updates) and rescheduling of the peak alerts.
class NotificationController extends ChangeNotifier with WidgetsBindingObserver {
  NotificationController({
    required SharedPreferences prefs,
    required this.db,
    required this.settings,
    required this.library,
    required this.navigation,
    NotificationService? service,
    DateTime Function()? clock,
  }) : _prefs = prefs, // ignore: prefer_initializing_formals
       _service = service ?? NotificationService.instance,
       _clock = clock ?? DateTime.now {
    _shoppingActive = _prefs.getBool(PrefKeys.shoppingModeActive) ?? false;
    _service.onResponse = handleResponse;
    _openLaunchNotification();
    settings.addListener(_onDataChanged);
    library.addListener(_onDataChanged);
    WidgetsBinding.instance.addObserver(this);
    // iPhone: a tap on the Live Activity opens the shopping list.
    LiveActivity.instance.onOpenShopping = () => openPayload(NotificationPayload.openShopping);
    LiveActivity.instance.takePendingOpen().then((open) {
      if (open) WidgetsBinding.instance.addPostFrameCallback((_) => openPayload(NotificationPayload.openShopping));
    });
    _schedulePeakSoon();
    // At startup the saved state may be stale (notification swiped
    // away, app force-closed): the real notification is checked.
    syncShoppingWithSystem();
  }

  final SharedPreferences _prefs;
  final FoodDatabase db;
  final SettingsController settings;
  final LibraryController library;
  final AppNavigation navigation;
  final NotificationService _service;
  final DateTime Function() _clock;

  late bool _shoppingActive;
  Timer? _debounce;

  bool get shoppingActive => _shoppingActive;
  bool get isSupported => _service.isSupported;

  S get _s => S(settings.language);

  NotificationContentBuilder get _builder => NotificationContentBuilder(
    db: db,
    resolver: settings.resolver,
    language: settings.language,
    disliked: library.dislikedIds,
  );

  /// Current content of the shopping notification (also used by previews).
  NotificationContent shoppingContent() => _builder.shopping(
    month: _clock().month - 1,
    shoppingIds: library.shoppingListIds,
    listMode: settings.shoppingListMode,
    fullList: settings.shoppingFullList,
    inCartIds: library.inCartIds,
    customItems: settings.shoppingShowOtherItems
        ? [
            for (final c in library.customItems)
              if (!c.done) c.text,
          ]
        : const [],
    hiddenOtherItems: settings.shoppingShowOtherItems ? 0 : library.customItems.where((c) => !c.done).length,
    pickedOtherItems: library.customItems.where((c) => c.done).length,
  );

  /// Turns shopping mode on/off. Returns false if the notification
  /// permission was denied.
  Future<bool> setShoppingMode(bool on) async {
    if (on && _service.isSupported && !await _service.requestPermission()) return false;
    _shoppingActive = on;
    await _prefs.setBool(PrefKeys.shoppingModeActive, on);
    notifyListeners();
    if (on) {
      await _service.showShopping(shoppingContent(), _s);
    } else {
      await _service.cancelShopping();
      // iPhone: the Live Activity has no "Close" button, so the storage tips
      // follow when shopping mode is turned off in the app.
      if (defaultTargetPlatform == TargetPlatform.iOS) await _showStorageTips();
    }
    return true;
  }

  Future<void> _showStorageTips() async {
    if (settings.storageTipsAfterShopping) {
      await _service.showStorageTips(_s, delayMinutes: settings.storageTipsDelay);
    }
  }

  /// Tap on a notification (or on "Close") with the app running.
  void handleResponse(NotificationResponse r) {
    if (r.actionId == NotificationService.closeActionId) {
      _shoppingActive = false;
      _prefs.setBool(PrefKeys.shoppingModeActive, false);
      notifyListeners();
      _showStorageTips();
      return;
    }
    openPayload(r.payload);
  }

  /// The app was opened by tapping a notification.
  Future<void> _openLaunchNotification() async {
    final response = await _service.launchResponse();
    if (response != null) openPayload(response.payload);
  }

  void openPayload(String? payload) {
    switch (payload) {
      case NotificationPayload.openShopping:
        navigation.open(tab: 1);
      case NotificationPayload.openSeason:
        navigation.open(tab: 0);
      case NotificationPayload.openStorage:
        navigation.open(route: AppNavigation.routeStorageTips);
      case final String p when p.startsWith('peak:'):
        navigation.open(tab: 0, month: int.tryParse(p.substring(5)));
    }
  }

  void _onDataChanged() {
    // List, language, zone or mode changed: update the open notification and
    // reschedule the alerts (with a short delay to group taps together).
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () async {
      if (_shoppingActive) await _service.showShopping(shoppingContent(), _s);
      await _reschedulePeak();
    });
  }

  PeakNotifMode? _lastMode;

  /// What the scheduled alerts depend on. Most changes (a tick on the shopping
  /// list, the look of the app) leave it as it is: nothing to reschedule.
  Object? _scheduledFor;

  void _schedulePeakSoon() => Future<void>.delayed(const Duration(seconds: 2), _reschedulePeak);

  Future<void> _reschedulePeak() async {
    final mode = settings.peakNotifMode;
    if (mode != PeakNotifMode.off && _lastMode != mode) {
      await _service.requestPermission();
    }
    _lastMode = mode;
    final now = _clock();
    final key = (
      mode,
      settings.resolver,
      settings.language,
      (now.year, now.month),
      library.favoriteIds,
      library.dislikedIds,
    );
    if (key == _scheduledFor) return;
    _scheduledFor = key;
    await _service.reschedulePeak(builder: _builder, mode: mode, favorites: library.favoriteIds, s: _s, now: now);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) syncShoppingWithSystem(refresh: true);
  }

  /// Aligns the "I'm out shopping" button with the real notification.
  /// "Close" pressed in the background writes from another isolate (re-read
  /// from disk); swiping the notification does not notify the app, so on Android
  /// it checks whether the notification is still visible. The off state is also
  /// saved: reopening the app does not turn the button back on by itself.
  @visibleForTesting
  Future<void> syncShoppingWithSystem({bool refresh = false}) async {
    await _prefs.reload();
    final saved = _prefs.getBool(PrefKeys.shoppingModeActive) ?? false;
    var active = saved;
    final visible = await _service.isShoppingVisible();
    if (visible != null) active = active && visible;
    if (saved != active) await _prefs.setBool(PrefKeys.shoppingModeActive, active);
    if (active != _shoppingActive) {
      _shoppingActive = active;
      notifyListeners();
    } else if (active && refresh) {
      await _service.showShopping(shoppingContent(), _s); // the month may have changed
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    settings.removeListener(_onDataChanged);
    library.removeListener(_onDataChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

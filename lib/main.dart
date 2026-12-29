import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/food_repository.dart';
import 'l10n/copy_service.dart';
import 'theme/icon_service.dart';
import 'providers/app_navigation.dart';
import 'providers/detail_layout_controller.dart';
import 'providers/home_controller.dart';
import 'providers/library_controller.dart';
import 'providers/notification_controller.dart';
import 'providers/settings_controller.dart';
import 'screens/climate_setup_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/root_shell.dart';
import 'theme/app_backdrop.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The grid thumbnails take about 150 MB decoded: over the default limit
  // (100 MB) they were decoded again on every scroll. The system can still
  // ask Flutter to empty the cache when memory is short.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 160 << 20;
  // Preferences and database are loaded before the first frame (the
  // native splash stays visible meanwhile): this way every screen, including
  // those opened with Navigator.push, finds the data already loaded.
  final (prefs, database, _, _) = await (
    SharedPreferences.getInstance(),
    FoodRepository.load(),
    CopyService.load(),
    IconService.load(),
  ).wait;
  runApp(PeakSeasonApp(prefs: prefs, database: database));
}

class PeakSeasonApp extends StatelessWidget {
  const PeakSeasonApp({super.key, required this.prefs, required this.database, this.now});

  final SharedPreferences prefs;
  final FoodDatabase database;

  /// Injectable "today" date for tests and previews.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<FoodDatabase>.value(value: database),
        ChangeNotifierProvider(create: (_) => AppNavigation()),
        ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
        ChangeNotifierProvider(
          create: (_) => LibraryController(prefs, knownIds: database.byId.keys.toSet(), redirects: database.idRedirects),
        ),
        ChangeNotifierProvider(create: (_) => HomeController(prefs, now: now)),
        ChangeNotifierProvider(create: (_) => DetailLayoutController(prefs)),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => NotificationController(
            prefs: prefs,
            db: database,
            settings: context.read<SettingsController>(),
            library: context.read<LibraryController>(),
            navigation: context.read<AppNavigation>(),
            clock: now == null ? null : () => now!,
          ),
        ),
      ],
      // Only what the MaterialApp itself uses: any other setting must not
      // rebuild the whole app.
      child: Selector<SettingsController, ({double frost, ThemeMode themeMode, Locale locale, Widget home})>(
        selector: (_, s) => (frost: s.frost, themeMode: s.themeMode, locale: s.locale, home: _home(s)),
        builder: (context, app, _) => MaterialApp(
          title: 'Peak Season',
          debugShowCheckedModeBanner: false,
          navigatorKey: context.read<AppNavigation>().navigatorKey,
          theme: AppTheme.light(frost: app.frost),
          darkTheme: AppTheme.dark(frost: app.frost),
          themeMode: app.themeMode,
          locale: app.locale,
          supportedLocales: const [Locale('it'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // On tablets and wide screens the content stays a centred,
          // well-proportioned column instead of stretching to full width.
          builder: (context, child) => AppBackdrop(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: child,
              ),
            ),
          ),
          home: AppBackdrop(child: app.home),
        ),
      ),
    );
  }
  /// First launch: welcome tour, climate zone, then the tabs.
  static Widget _home(SettingsController s) => !s.onboardingSeen
      ? const OnboardingScreen()
      : !s.climateSetupDone
      ? const ClimateSetupScreen()
      : const RootShell();
}

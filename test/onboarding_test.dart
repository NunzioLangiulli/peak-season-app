import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peak_season/data/food_repository.dart';
import 'package:peak_season/l10n/copy_service.dart';
import 'package:peak_season/models/app_enums.dart';
import 'package:peak_season/providers/settings_controller.dart';
import 'package:peak_season/screens/climate_setup_screen.dart';
import 'package:peak_season/screens/onboarding_screen.dart';
import 'package:peak_season/theme/icon_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Welcome tour: shown until it is completed or skipped, then never again.
void main() {
  late FoodDatabase db;

  setUpAll(() {
    db = FoodRepository.parseDatabase(File('assets/data/database.json').readAsStringSync());
    CopyService.loadFromString(File('assets/data/ui_copy.json').readAsStringSync());
    IconService.loadFromString(File('assets/data/ui_config.json').readAsStringSync());
  });

  Future<(SettingsController, SharedPreferences)> pumpTour(
    WidgetTester tester, {
    Size size = const Size(390, 844),
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsController(prefs, systemLanguage: 'it');
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<FoodDatabase>.value(value: db),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: Consumer<SettingsController>(
          builder: (_, st, _) => MaterialApp(
            home: !st.onboardingSeen
                ? const OnboardingScreen()
                : !st.climateSetupDone
                ? const ClimateSetupScreen()
                : const Text('home'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (settings, prefs);
  }

  testWidgets('first launch shows the tour; Skip marks it as seen', (tester) async {
    final (settings, prefs) = await pumpTour(tester);
    expect(settings.onboardingSeen, isFalse);
    expect(find.text(CopyService.t('onboarding.welcome_title', lang: settings.language)), findsOneWidget);

    await tester.tap(find.text(CopyService.t('onboarding.skip', lang: settings.language)));
    await tester.pumpAndSettle();
    expect(settings.onboardingSeen, isTrue);
    expect(prefs.getBool('onboardingSeen'), isTrue);
    // then the climate zone screen, once
    expect(find.byType(ClimateSetupScreen), findsOneWidget);
    await tester.tap(find.text('Continentale'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CopyService.t('onboarding.start', lang: settings.language)));
    await tester.pumpAndSettle();
    expect(settings.zone, ClimaticZone.continental);
    expect(prefs.getBool('climateSetupDone'), isTrue);
    expect(find.text('home'), findsOneWidget);
    expect(SettingsController(prefs).climateSetupDone, isTrue);
  });

  testWidgets('Next goes through every page, Get Started closes the tour', (tester) async {
    final (settings, _) = await pumpTour(tester);
    final lang = settings.language;
    // Every key exists and every {param} is filled in, on every page.
    void checkPage() {
      for (final w in tester.widgetList<Text>(find.byType(Text))) {
        final text = w.data ?? '';
        expect(text.contains('onboarding.'), isFalse, reason: text);
        expect(text.contains('{'), isFalse, reason: text);
      }
    }

    expect(find.textContaining('${db.items.length}'), findsWidgets);
    for (var i = 0; i < 6; i++) {
      checkPage();
      await tester.tap(find.text(CopyService.t('onboarding.next', lang: lang)));
      await tester.pumpAndSettle();
    }
    checkPage();
    expect(find.text(CopyService.t('onboarding.ready_title', lang: lang)), findsOneWidget);
    // first launch: the climate zone screen follows, so the last button is "Next"
    await tester.tap(find.text(CopyService.t('onboarding.next', lang: lang)));
    await tester.pumpAndSettle();
    expect(settings.onboardingSeen, isTrue);
    expect(find.byType(ClimateSetupScreen), findsOneWidget);
    checkPage();
  });

  testWidgets('small screen: long pages scroll instead of overflowing', (tester) async {
    final (settings, _) = await pumpTour(tester, size: const Size(320, 568));
    final next = find.text(CopyService.t('onboarding.next', lang: settings.language));
    for (var i = 0; i < 6; i++) {
      // Overflows would be reported as test exceptions.
      await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  group('first launch defaults', () {
    Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
      SharedPreferences.setMockInitialValues(values);
      return SharedPreferences.getInstance();
    }

    test('language from the phone: Italian, English for any other language, then saved', () async {
      expect(SettingsController(await prefsWith({}), systemLanguage: 'it').language, AppLanguage.it);
      final prefs = await prefsWith({});
      expect(SettingsController(prefs, systemLanguage: 'de').language, AppLanguage.en);
      expect(prefs.getString('language'), 'en');
      // saved: it no longer follows the phone
      expect(SettingsController(prefs, systemLanguage: 'it').language, AppLanguage.en);
    });

    test('existing users keep their language after an update', () async {
      final prefs = await prefsWith({'onboardingSeen': true});
      expect(SettingsController(prefs, systemLanguage: 'en').language, AppLanguage.it);
    });

    test('theme follows the system', () async {
      expect(SettingsController(await prefsWith({}), systemLanguage: 'it').themeMode, ThemeMode.system);
    });

    test('climate zone screen only on the first configuration, never after an update', () async {
      expect(SettingsController(await prefsWith({}), systemLanguage: 'it').climateSetupDone, isFalse);
      // tour seen before this version, or a zone already saved: no screen
      expect(SettingsController(await prefsWith({'onboardingSeen': true})).climateSetupDone, isTrue);
      expect(SettingsController(await prefsWith({'climaticZone': 'boreal'})).climateSetupDone, isTrue);
      // app closed between the tour and the zone screen: it still shows
      final prefs = await prefsWith({});
      SettingsController(prefs, systemLanguage: 'it').setOnboardingSeen(true);
      expect(SettingsController(prefs).climateSetupDone, isFalse);
    });
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peak_season/data/food_repository.dart';
import 'package:peak_season/l10n/copy_service.dart';
import 'package:peak_season/providers/settings_controller.dart';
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
    final settings = SettingsController(prefs);
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<FoodDatabase>.value(value: db),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: Consumer<SettingsController>(
          builder: (_, st, _) => MaterialApp(home: st.onboardingSeen ? const Text('home') : const OnboardingScreen()),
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
    expect(find.text('home'), findsOneWidget);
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
    await tester.tap(find.text(CopyService.t('onboarding.start', lang: lang)));
    await tester.pumpAndSettle();
    expect(settings.onboardingSeen, isTrue);
    expect(find.text('home'), findsOneWidget);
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
}

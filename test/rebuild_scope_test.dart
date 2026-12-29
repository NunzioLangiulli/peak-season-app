import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peak_season/data/food_repository.dart';
import 'package:peak_season/providers/app_navigation.dart';
import 'package:peak_season/providers/detail_layout_controller.dart';
import 'package:peak_season/providers/home_controller.dart';
import 'package:peak_season/providers/library_controller.dart';
import 'package:peak_season/providers/settings_controller.dart';
import 'package:peak_season/screens/detail/detail_gallery.dart';
import 'package:peak_season/screens/detail/detail_section_card.dart';
import 'package:peak_season/screens/food_detail_screen.dart';
import 'package:peak_season/screens/root_shell.dart';
import 'package:peak_season/screens/shopping/shopping_cards.dart';
import 'package:peak_season/widgets/food_cards.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_harness.dart';

/// The app stays smooth because a change updates only the widgets that show
/// it. These tests fail if a tap starts rebuilding a whole screen again.
void main() {
  late FoodDatabase db;

  setUpAll(() => db = loadAssets());

  /// Runs [change] and returns how many widgets of each type were rebuilt
  /// until everything is still again.
  Future<Map<Type, int>> rebuilt(WidgetTester tester, FutureOr<void> Function() change) async {
    final counts = <Type, int>{};
    debugOnRebuildDirtyWidget = (e, _) => counts.update(e.widget.runtimeType, (n) => n + 1, ifAbsent: () => 1);
    await change();
    await tester.pumpAndSettle();
    debugOnRebuildDirtyWidget = null;
    return counts;
  }

  testWidgets('a favourite updates its own card, not the Home', (tester) async {
    await withApp(tester, db, (context) async {
      final card = tester.widget<FoodGridCard>(find.byType(FoodGridCard).first);
      final counts = await rebuilt(tester, () => context.read<LibraryController>().toggleFavorite(card.entry.item.id));
      expect(counts[MaterialApp], isNull);
      expect(counts[RootShell], isNull);
      expect(counts[FoodGridCard] ?? 0, lessThanOrEqualTo(1));
    });
  });

  testWidgets('a setting saved again with the same value rebuilds nothing', (tester) async {
    await withApp(tester, db, (context) async {
      final settings = context.read<SettingsController>();
      final counts = await rebuilt(tester, () {
        settings.setFrost(settings.frost);
        settings.setPeakNotifMode(settings.peakNotifMode);
        settings.setLanguage(settings.language);
      });
      expect(counts, isEmpty);
    });
  });

  testWidgets('a favourite does not touch the shopping list', (tester) async {
    final ids = [for (final i in db.items.take(3)) i.id];
    await withApp(tester, db, prefs: {'shoppingListIds': ids}, (context) async {
      context.read<AppNavigation>().selectTab(1);
      await tester.pumpAndSettle();
      expect(find.byType(ShoppingCard), findsWidgets);
      final counts = await rebuilt(tester, () => context.read<LibraryController>().toggleFavorite(ids.first));
      expect(counts[ShoppingCard], isNull);
    });
  });

  testWidgets('product page: every section is built, and a new photo leaves them alone', (tester) async {
    await withApp(tester, db, (context) async {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const FoodDetailScreen(itemId: 'pomodoro_tomato')),
      );
      await tester.pumpAndSettle();
      final sections = {
        for (final card in tester.widgetList<DetailSectionCard>(find.byType(DetailSectionCard, skipOffstage: false)))
          card.id,
      };
      // the sections that only some products have
      expect(DetailSection.values.toSet().difference(sections), everyElement(isIn(_optional)));

      final gallery = find.descendant(of: find.byType(FoodDetailScreen), matching: find.byType(PageView));
      final counts = await rebuilt(tester, () => tester.fling(gallery, const Offset(-300, 0), 1000));
      expect(counts[DetailGallery], greaterThan(0));
      expect(counts[DetailSectionCard], isNull);
      expect(counts[FoodDetailScreen], isNull);
    });
  });

  test('Home lists are computed once until something changes', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final home = HomeController(prefs, now: DateTime(2026, 6, 15));
    final library = LibraryController(prefs);
    final settings = SettingsController(prefs, systemLanguage: 'it');
    HomeLists lists() =>
        home.computeLists(db: db, library: library, resolver: settings.resolver, language: settings.language);
    final first = lists();
    expect(identical(lists().main, first.main), isTrue);
    home.setMonth(0);
    expect(identical(lists().main, first.main), isFalse);
  });
}

const _optional = {
  DetailSection.varieties,
  DetailSection.productionItaly,
  DetailSection.allergens,
  DetailSection.garden,
};

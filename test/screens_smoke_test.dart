import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peak_season/data/food_repository.dart';
import 'package:peak_season/models/app_enums.dart';
import 'package:peak_season/models/glossary.dart';
import 'package:peak_season/providers/app_navigation.dart';
import 'package:peak_season/providers/detail_layout_controller.dart';
import 'package:peak_season/screens/detail/detail_header.dart';
import 'package:peak_season/screens/detail_sections_screen.dart';
import 'package:peak_season/screens/family_screen.dart';
import 'package:peak_season/screens/food_detail_screen.dart';
import 'package:peak_season/screens/storage_tips_screen.dart';
import 'package:peak_season/screens/sustainable_diet_screen.dart';
import 'package:peak_season/widgets/section_links.dart';
import 'package:provider/provider.dart';

import 'app_harness.dart';

/// Every screen opens without errors. Some mistakes (such as reading a
/// provider in the wrong place) only show in debug mode, never in the
/// release build used for the previews.
void main() {
  late FoodDatabase db;

  setUpAll(() => db = loadAssets());

  Future<void> open(WidgetTester tester, BuildContext context, Widget page) async {
    final navigator = Navigator.of(context)..push(MaterialPageRoute<void>(builder: (_) => page));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '$page');
    navigator.pop();
    await tester.pumpAndSettle();
  }

  for (final language in AppLanguage.values) {
    final prefs = {
      'language': language.name,
      'shoppingListIds': _listed,
      'inCartIds': [_listed.first],
      'customShoppingItems': ['{"id":"custom-1","text":"Latte","done":false}'],
    };

    testWidgets('tabs, views and secondary pages (${language.name})', (tester) async {
      for (final view in HomeViewMode.values) {
        await withApp(tester, db, prefs: {...prefs, 'homeViewMode': view.name}, size: _tall, (context) async {
          expect(tester.takeException(), isNull, reason: view.name);
        });
      }
      await withApp(tester, db, prefs: prefs, size: _tall, (context) async {
        for (final tab in [1, 2]) {
          context.read<AppNavigation>().selectTab(tab);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'tab $tab');
        }
        await open(tester, context, const StorageTipsScreen());
        await open(tester, context, const DetailSectionsScreen());
        await open(tester, context, const SustainableDietScreen());
        await open(tester, context, const FamilyScreen(family: 'Rosaceae'));
      });
    });
  }

  testWidgets('a "?" link opens the collapsed section it points to and scrolls to it', (tester) async {
    const field = 'nutrition_and_sustainability.culinary_waste_reduction';
    final item = db.items.firstWhere((i) => !i.raw.text(field).isEmpty);
    await withApp(tester, db, prefs: {'detailSectionModes': ['curiosities:collapsed']}, (context) async {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FoodDetailScreen(itemId: item.id)));
      await tester.pumpAndSettle();
      final text = find.textContaining(item.raw.text(field).of(AppLanguage.it), skipOffstage: false);
      expect(text, findsNothing);
      final links = SectionLinks.maybeOf(tester.element(find.byType(DetailHeader)))!;
      expect(links.canOpen(field), isTrue);
      links.open(field);
      await tester.pump(); // the section opens first, then the page scrolls
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(text.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  // A sample of the products; all of them (about 1.5 minutes) with
  // ALL_PAGES=1 in the environment.
  final step = Platform.environment['ALL_PAGES'] == '1' ? 1 : 12;
  testWidgets('product pages', timeout: const Timeout(Duration(minutes: 5)), (tester) async {
    await withApp(tester, db, (context) async {
      for (var i = 0; i < db.items.length; i += step) {
        final id = db.items[i].id;
        final navigator = Navigator.of(context)
          ..push(
            PageRouteBuilder<void>(
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
              pageBuilder: (_, _, _) => FoodDetailScreen(itemId: id),
            ),
          );
        // one section per frame
        for (var frame = 0; frame < DetailSection.values.length; frame++) {
          await tester.pump();
        }
        expect(tester.takeException(), isNull, reason: id);
        navigator.pop();
        await tester.pump();
      }
    });
  });
}

/// Products of the test shopping list.
const _listed = ['mela_apple', 'zucca_pumpkin', 'pomodoro_tomato', 'finocchio_fennel'];

/// Long pages are built down to the end.
const _tall = Size(420, 2600);

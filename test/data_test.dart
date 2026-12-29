import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:peak_season/data/food_repository.dart';
import 'package:peak_season/data/seasonality_resolver.dart';
import 'package:peak_season/models/app_enums.dart';
import 'package:peak_season/models/food_item.dart';
import 'package:peak_season/models/glossary.dart';
import 'package:peak_season/models/season_state.dart';
import 'package:peak_season/providers/home_controller.dart';
import 'package:peak_season/providers/library_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late FoodDatabase db;

  setUpAll(() {
    db = FoodRepository.parseDatabase(File('assets/data/database.json').readAsStringSync());
  });

  test('the real database loads with all Phase 2 fields', () {
    expect(db.items.length, 152);
    final garlic = db.byId['aglio_garlic']!;
    expect(garlic.name.it, 'Aglio');
    expect(garlic.name.en, 'Garlic');
    expect(garlic.category, FoodCategory.verdura);
    expect(garlic.primaryImage, 'aglio_garlic_02.jpg');
    expect(garlic.gallery.first, 'aglio_garlic_02.jpg');
    expect(garlic.hasDopIgp, isTrue);
    expect(garlic.cardShortStorage.of(AppLanguage.en), isNotEmpty);
    expect(garlic.shoppingListPreview.of(AppLanguage.it), isNotEmpty);
    expect(garlic.seasonality.italyMacroAreas.keys, containsAll(['nord', 'centro', 'sud_isole']));
    expect(db.seasonLegend.length, 7); // includes from_storage
    expect(db.seasonLegend[SeasonState.fromStorage]?.description.it, isNotEmpty);
    expect(db.zoneCountries[ClimaticZone.mediterranean], contains('Italy'));
    expect(db.sustainableDiet.text.it, isNotEmpty);
  });

  test('every referenced image exists in the WebP assets', () {
    for (final item in db.items) {
      if (item.primaryImage != null) {
        expect(File(AssetPaths.thumb(item.primaryImage!)).existsSync(), isTrue, reason: item.primaryImage);
      }
      for (final f in item.gallery) {
        expect(File(AssetPaths.full(f)).existsSync(), isTrue, reason: f);
      }
    }
  });

  test('every product has card texts in IT and EN', () {
    for (final item in db.items) {
      for (final lang in AppLanguage.values) {
        expect(item.name.of(lang), isNotEmpty, reason: item.id);
        expect(item.cardShortStorage.of(lang), isNotEmpty, reason: item.id);
      }
    }
  });

  group('SeasonalityResolver (estimates from the database)', () {
    test('exact Italian macro-area', () {
      const r = SeasonalityResolver(zone: ClimaticZone.mediterranean, area: ItalyMacroArea.nord);
      final cal = r.resolve(db.byId['aglio_garlic']!);
      expect(cal.isApproximate, isFalse);
      expect(cal.sourceKey, 'nord');
    });

    test('zone without data: database estimate marked ≈, or nothing if turned off', () {
      final cece = db.byId['cece_chickpea']!; // nessuna zona EUFIC vera
      const approx = SeasonalityResolver(zone: ClimaticZone.pannonian, area: ItalyMacroArea.nord);
      final cal = approx.resolve(cece);
      expect(cal.isApproximate, isTrue);
      expect(cal.sourceKey, cece.seasonality.estimatedZones['pannonian']!.from);
      const strict = SeasonalityResolver(
        zone: ClimaticZone.pannonian,
        area: ItalyMacroArea.nord,
        allowApproximate: false,
      );
      expect(strict.resolve(cece).hasData, isFalse);
    });

    test('no data and no estimate: unknown state', () {
      final cece = db.byId['cece_chickpea']!; // Atlantic: neither data nor estimate
      const r = SeasonalityResolver(zone: ClimaticZone.atlantic, area: ItalyMacroArea.nord);
      final cal = r.resolve(cece);
      expect(cal.hasData, isFalse);
      expect(cal.months.toSet(), {SeasonState.unknown});
    });

    test('zone with real data is not an estimate', () {
      final parsnip = db.byId['pastinaca_parsnip']!;
      const r = SeasonalityResolver(zone: ClimaticZone.continental, area: ItalyMacroArea.nord);
      expect(r.resolve(parsnip).isApproximate, isFalse);
    });

    test('exotic produce: "not grown here" from the database', () {
      final passion = db.byId['maracuja_passion_fruit']!;
      const r = SeasonalityResolver(zone: ClimaticZone.boreal, area: ItalyMacroArea.nord);
      expect(r.resolve(passion).months.toSet(), {SeasonState.notApplicable});
    });
  });

  test('sorting: peak → early → in season → end → n.a. → out → unknown, then alphabetical', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final home = HomeController(prefs, now: DateTime(2026, 11, 6))..setIncludeNoData(true);
    final list = home.computeLists(
      db: db,
      library: LibraryController(prefs),
      resolver: const SeasonalityResolver(zone: ClimaticZone.mediterranean, area: ItalyMacroArea.nord),
      language: AppLanguage.it,
    ).main;
    expect(list.length, 152);
    for (var i = 1; i < list.length; i++) {
      final a = list[i - 1], b = list[i];
      final ra = a.calendar.at(10).sortRank, rb = b.calendar.at(10).sortRank;
      expect(ra <= rb, isTrue);
      if (ra == rb) {
        expect(normalizeForSearch(a.item.name.it).compareTo(normalizeForSearch(b.item.name.it)) <= 0, isTrue);
      }
    }
  });

  test('search: the common name ranks first ("riso" → Riso)', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final lib = LibraryController(prefs);
    final home = HomeController(prefs, now: DateTime(2026, 11, 6));
    const r = SeasonalityResolver(zone: ClimaticZone.mediterranean, area: ItalyMacroArea.nord);
    String first(String q) {
      home.setQuery(q);
      final l = home.computeLists(db: db, library: lib, resolver: r, language: AppLanguage.it);
      return [...l.main, ...l.noData].first.item.name.it;
    }

    for (final q in ['riso', 'mela', 'pomodoro', 'zucca', 'aglio']) {
      expect(normalizeForSearch(first(q)), startsWith(q), reason: 'search "$q"');
    }
    home.setQuery('');
  });

  test('filters: hidden, favourites, categories, search', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final lib = LibraryController(prefs)
      ..toggleDisliked('aglio_garlic')
      ..toggleFavorite('mela_apple');
    final home = HomeController(prefs, now: DateTime(2026, 11, 6));
    const r = SeasonalityResolver(zone: ClimaticZone.mediterranean, area: ItalyMacroArea.nord);
    List<String> ids() =>
        [for (final e in home.computeLists(db: db, library: lib, resolver: r, language: AppLanguage.it).main) e.item.id];

    expect(ids(), isNot(contains('aglio_garlic')));
    home.setShowHidden(true);
    expect(ids(), contains('aglio_garlic'));
    home.setShowHidden(false);

    home.setQuickFilter(QuickFilter.favorites);
    expect(ids(), ['mela_apple']);
    home.setQuickFilter(QuickFilter.all);

    home.toggleQuickCategory(QuickCategory.fruit);
    expect(ids().every((id) => db.byId[id]!.category == FoodCategory.frutta), isTrue);
    expect(home.advancedFilterCount, 1);
    // Fruit + Other = 4 filters; Other lights up, no tag (all three of them)
    home.toggleQuickCategory(QuickCategory.other);
    expect(home.advancedFilterCount, 4);
    expect(home.quickCategories, {QuickCategory.fruit, QuickCategory.other});
    expect(home.otherCategoryTags, isEmpty);
    expect(ids().any((id) => db.byId[id]!.category == FoodCategory.funghi), isTrue);
    // Removing mushrooms from the filters, Other stays lit and the tags appear
    home.toggleCategory(FoodCategory.funghi);
    expect(home.quickCategories, contains(QuickCategory.other));
    expect(home.otherCategoryTags, {FoodCategory.erbeSpezie, FoodCategory.cereali});
    home.toggleQuickCategory(QuickCategory.all);
    expect(home.advancedFilterCount, 0);

    home.toggleRipening('climaterico');
    expect(ids().every((id) => db.byId[id]!.ripeningType == 'climaterico'), isTrue);
    home.toggleRipening('climaterico');
    home.toggleCarbon('low');
    home.toggleWater('high');
    expect(ids().every((id) => db.byId[id]!.carbonLevel == 'low' && db.byId[id]!.waterLevel == 'high'), isTrue);
    home.resetAdvanced();

    home.setQuery('Solanàcea'); // botanical family, ignoring accents/case
    expect(ids(), contains('pomodoro_tomato'));
    home.setQuery('tomato');
    expect(ids(), contains('pomodoro_tomato'));
    // singolare e plurale, in italiano e in inglese
    home.setQuery('pomodori');
    expect(ids(), contains('pomodoro_tomato'));
    home.setQuery('tomatoes');
    expect(ids(), contains('pomodoro_tomato'));
    home.setQuery('mele');
    expect(ids(), contains('mela_apple'));
    home.setQuery('apples');
    expect(ids(), contains('mela_apple'));
  });

  test('botanical family: Solanaceae groups tomato, aubergine, pepper', () {
    final ids = db.items.where((i) => i.family == 'Solanaceae').map((i) => i.id).toSet();
    expect(ids, containsAll(['pomodoro_tomato', 'melanzana_eggplant', 'peperone_bell_pepper']));
  });

  test('family names and reference order from the database', () {
    expect(db.familyName('Solanaceae').it, 'Solanacee');
    expect(db.referenceOrder.first, 'italy_national');
  });

  test('edible parts: texts resolved in IT and EN, null or partial for some products', () {
    var withParts = 0, both = 0;
    for (final i in db.items) {
      const base = 'nutrition_and_sustainability.edible_parts';
      if (i.raw.at(base) == null) continue;
      withParts++;
      final eaten = i.raw.text('$base.edible');
      final discarded = i.raw.text('$base.discarded');
      expect(eaten.it.isNotEmpty || discarded.it.isNotEmpty, isTrue, reason: i.id);
      for (final t in [eaten, discarded]) {
        if (t.it.isEmpty) continue;
        expect(t.en, isNotEmpty, reason: i.id);
        expect('${t.it}${t.en}', isNot(contains('corpus_ref')), reason: i.id);
      }
      if (eaten.it.isNotEmpty && discarded.it.isNotEmpty) both++;
    }
    expect(withParts, greaterThan(0));
    expect(withParts, lessThan(db.items.length)); // the row hides when missing
    expect(both, greaterThan(0));
    expect(db.fieldHelp["nutrition_and_sustainability.edible_parts"], ["edible_parts", "edible_portion"]);
  });

  test('production_italy: macro-area shares, top regions with names, null for some products', () {
    var withData = 0;
    for (final i in db.items) {
      final p = i.raw.obj('production_italy');
      if (p.isEmpty) continue;
      withData++;
      final shares = (p['macro_area_share_pct'] as Map).values.cast<num>();
      expect(shares.fold<num>(0, (a, b) => a + b), closeTo(100, 0.5), reason: i.id);
      final top = (p['top_regions'] as List).cast<Map>();
      expect(top.length, inInclusiveRange(1, 3), reason: i.id);
      for (final r in top) {
        expect(db.regionNames['${r['region']}']?.it, isNotEmpty, reason: '${i.id} ${r['region']}');
        expect(db.regionNames['${r['region']}']?.en, isNotEmpty, reason: '${i.id} ${r['region']}');
      }
      expect(i.raw.text('production_italy.istat_crop_label').en, isNotEmpty, reason: i.id);
      if ((p['combined_with'] as List).isNotEmpty) {
        expect(i.raw.text('production_italy.note').it, isNotEmpty, reason: i.id);
      }
    }
    expect(withData, greaterThan(0));
    expect(withData, lessThan(db.items.length)); // the section hides when missing
  });

  test('field_phenology: stages with months and labels, only for a few products', () {
    final withData = [for (final i in db.items) if (i.raw.obj('field_phenology').isNotEmpty) i];
    expect(withData, isNotEmpty);
    expect(withData.length, lessThan(db.items.length));
    for (final i in withData) {
      final variants = (i.raw.obj('field_phenology')['variants'] as List).cast<Map>();
      expect(variants, isNotEmpty, reason: i.id);
      for (final v in variants) {
        for (final st in (v['stages'] as List).cast<Map>()) {
          expect(LocalizedText.fromJson(st['label']).en, isNotEmpty, reason: i.id);
          for (final cell in [...(st['italy'] as Map).values, ...(st['eufic_zones'] as Map).values]) {
            if (cell == null) continue;
            for (final m in (cell as Map)['months'] as List) {
              expect(m, inInclusiveRange(1, 12), reason: i.id);
            }
          }
        }
      }
    }
  });

  test('glossary section_links: "Cosa Si Mangia" links the Zero Waste section, word in both texts', () {
    final e = db.entries(['edible_parts']).single;
    expect(e.sectionLinks, isNotEmpty);
    for (final l in e.sectionLinks) {
      expect(l.field, 'nutrition_and_sustainability.culinary_waste_reduction');
      expect(e.text.it, contains(l.text.it));
      expect(e.text.en, contains(l.text.en));
    }
  });
}

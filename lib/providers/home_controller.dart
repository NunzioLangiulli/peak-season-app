import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/food_repository.dart';
import '../data/seasonality_resolver.dart';
import '../models/app_enums.dart';
import '../models/food_item.dart';
import '../models/season_state.dart';
import 'library_controller.dart';
import 'toggled.dart';

/// Product ready for the UI: calendar already resolved for the user's zone.
class FoodEntry {
  const FoodEntry(this.item, this.calendar);
  final FoodItem item;
  final SeasonCalendar calendar;
}

/// Products of the month: [main] list, and [noData] for the separate "No Data
/// for This Zone" section (empty if [HomeController.includeNoData] is on or if
/// a seasonal-state filter is active).
typedef HomeLists = ({List<FoodEntry> main, List<FoodEntry> noData});

/// State of the Peak Season screen: month, view, filters, search.
class HomeController extends ChangeNotifier {
  HomeController(this._prefs, {DateTime? now})
    : _month = (now ?? DateTime.now()).month - 1,
      currentMonth = (now ?? DateTime.now()).month - 1 {
    _viewMode = HomeViewMode.fromName(_prefs.getString(_kView));
    _showHidden = _prefs.getBool(_kShowHidden) ?? false;
    _includeNoData = _prefs.getBool(_kIncludeNoData) ?? false;
  }

  static const _kView = 'homeViewMode';
  static const _kShowHidden = 'showHiddenTemporarily';
  static const _kIncludeNoData = 'includeFoodsWithoutData';

  final SharedPreferences _prefs;

  /// Real month at startup (0-11).
  final int currentMonth;
  int _month;
  late HomeViewMode _viewMode;
  QuickFilter _quickFilter = QuickFilter.all;
  Set<FoodCategory> _categories = const {};
  Set<SeasonState> _states = const {};
  Set<String> _ripening = const {};
  Set<String> _storage = const {};
  Set<String> _carbon = const {};
  Set<String> _water = const {};
  bool _dopOnly = false;
  late bool _showHidden;
  late bool _includeNoData;
  String _query = '';
  bool _searchOpen = false;

  int get month => _month;
  HomeViewMode get viewMode => _viewMode;
  QuickFilter get quickFilter => _quickFilter;
  // The filter sets are immutable, replaced on every change (see [toggled]).
  Set<FoodCategory> get categories => _categories;
  Set<SeasonState> get states => _states;

  /// Advanced filters by database code: `ripening_type`,
  /// `primary_location`, carbon and water footprint level.
  Set<String> get ripening => _ripening;
  Set<String> get storage => _storage;
  Set<String> get carbon => _carbon;
  Set<String> get water => _water;
  bool get dopOnly => _dopOnly;
  bool get showHidden => _showHidden;

  /// If true, products without data for the zone are in the main
  /// list (at the bottom, with grey dots); otherwise in a separate,
  /// collapsed "No Data for This Zone" section.
  bool get includeNoData => _includeNoData;
  String get query => _query;
  bool get searchOpen => _searchOpen;

  /// Categories grouped under "Other" in the quick bar.
  static const otherCategories = {FoodCategory.erbeSpezie, FoodCategory.funghi, FoodCategory.cereali};

  /// Buttons lit in the quick bar, derived from the chosen categories
  /// (also from the advanced filters): "Other" lights up if at least one of the
  /// its sub-categories.
  Set<QuickCategory> get quickCategories {
    if (_categories.isEmpty) return {QuickCategory.all};
    return {
      if (_categories.contains(FoodCategory.frutta)) QuickCategory.fruit,
      if (_categories.contains(FoodCategory.verdura)) QuickCategory.vegetables,
      if (_categories.any(otherCategories.contains)) QuickCategory.other,
    };
  }

  /// Sub-categories of "Other" to show as tags under the bar: only if
  /// not all three are selected (with all three the lit button is enough).
  Set<FoodCategory> get otherCategoryTags {
    final sel = _categories.where(otherCategories.contains).toSet();
    return sel.length == otherCategories.length ? const {} : sel;
  }

  /// Number of active filters (badge on the filter icon): each chosen
  /// value counts as one, including the quick-bar categories
  /// (e.g. Fruit + Other = 4).
  int get advancedFilterCount =>
      _categories.length +
      _states.length +
      _ripening.length +
      _storage.length +
      _carbon.length +
      _water.length +
      (_dopOnly ? 1 : 0) +
      (_showHidden ? 1 : 0) +
      (_includeNoData ? 1 : 0);

  bool get hasAnyFilter =>
      _quickFilter != QuickFilter.all ||
      _categories.isNotEmpty ||
      _states.isNotEmpty ||
      _ripening.isNotEmpty ||
      _storage.isNotEmpty ||
      _carbon.isNotEmpty ||
      _water.isNotEmpty ||
      _dopOnly ||
      _query.isNotEmpty;

  void setMonth(int m) {
    m %= 12;
    if (m == _month) return;
    _month = m;
    notifyListeners();
  }

  void cycleViewMode() {
    _viewMode = _viewMode.next;
    _prefs.setString(_kView, _viewMode.name);
    notifyListeners();
  }

  void setQuickFilter(QuickFilter f) {
    _quickFilter = _quickFilter == f ? QuickFilter.all : f;
    notifyListeners();
  }

  /// Tap on a quick-bar button: All clears the categories,
  /// Fruit and Vegetables toggle on and off, Other selects (or removes)
  /// all three of its sub-categories.
  void toggleQuickCategory(QuickCategory c) => _setCategories(switch (c) {
    QuickCategory.all => const {},
    QuickCategory.fruit => toggled(_categories, FoodCategory.frutta),
    QuickCategory.vegetables => toggled(_categories, FoodCategory.verdura),
    QuickCategory.other when _categories.containsAll(otherCategories) => _categories.difference(otherCategories),
    QuickCategory.other => _categories.union(otherCategories),
  });

  void toggleCategory(FoodCategory c) => _setCategories(toggled(_categories, c));

  /// All the categories together are the same as no filter.
  void _setCategories(Set<FoodCategory> next) {
    _categories = next.length == FoodCategory.values.length ? const {} : Set.unmodifiable(next);
    notifyListeners();
  }

  void toggleState(SeasonState s) {
    _states = toggled(_states, s);
    notifyListeners();
  }

  void toggleRipening(String code) {
    _ripening = toggled(_ripening, code);
    notifyListeners();
  }

  void toggleStorage(String code) {
    _storage = toggled(_storage, code);
    notifyListeners();
  }

  void toggleCarbon(String code) {
    _carbon = toggled(_carbon, code);
    notifyListeners();
  }

  void toggleWater(String code) {
    _water = toggled(_water, code);
    notifyListeners();
  }

  void setDopOnly(bool v) {
    _dopOnly = v;
    notifyListeners();
  }

  void setShowHidden(bool v) {
    _showHidden = v;
    _prefs.setBool(_kShowHidden, v);
    notifyListeners();
  }

  void setIncludeNoData(bool v) {
    _includeNoData = v;
    _prefs.setBool(_kIncludeNoData, v);
    notifyListeners();
  }

  void setQuery(String q) {
    _query = q;
    notifyListeners();
  }

  void setSearchOpen(bool open) {
    _searchOpen = open;
    if (!open) _query = '';
    notifyListeners();
  }

  void resetAdvanced() {
    _categories = const {};
    _states = const {};
    _ripening = const {};
    _storage = const {};
    _carbon = const {};
    _water = const {};
    _dopOnly = false;
    _showHidden = false;
    _prefs.setBool(_kShowHidden, false);
    _includeNoData = false;
    _prefs.setBool(_kIncludeNoData, false);
    notifyListeners();
  }

  void resetAll() {
    _quickFilter = QuickFilter.all;
    _query = '';
    _searchOpen = false;
    resetAdvanced();
  }

  Object? _listsKey;
  late HomeLists _lists;

  /// Lists for the month: filters and sorting applied. Products without data
  /// for the zone are kept apart unless [includeNoData] is on: a product
  /// without data must never look "in season" mixed with the others.
  ///
  /// The result is kept until something it depends on changes, so the same
  /// object comes back and the widgets using it are not rebuilt.
  HomeLists computeLists({
    required FoodDatabase db,
    required LibraryController library,
    required SeasonalityResolver resolver,
    required AppLanguage language,
  }) {
    final key = (
      (db, resolver, language, _month, _query),
      (_categories, _states, _ripening, _storage, _carbon, _water, _dopOnly, _includeNoData),
      _showHidden ? null : library.dislikedIds,
      _quickFilter == QuickFilter.favorites ? library.favoriteIds : null,
    );
    if (key != _listsKey) {
      _lists = _computeLists(db, library, resolver, language);
      _listsKey = key;
    }
    return _lists;
  }

  HomeLists _computeLists(
    FoodDatabase db,
    LibraryController library,
    SeasonalityResolver resolver,
    AppLanguage language,
  ) {
    final q = normalizeForSearch(_query);
    final main = <FoodEntry>[];
    final noData = <FoodEntry>[];
    for (final item in db.items) {
      if (!_showHidden && library.isDisliked(item.id)) continue;
      if (_quickFilter == QuickFilter.favorites && !library.isFavorite(item.id)) continue;
      if (_categories.isNotEmpty && !_categories.contains(item.category)) continue;
      if (_dopOnly && !item.hasDopIgp) continue;
      if (_ripening.isNotEmpty && !_ripening.contains(item.ripeningType)) continue;
      if (_storage.isNotEmpty && !_storage.contains(item.primaryLocation)) continue;
      if (_carbon.isNotEmpty && !_carbon.contains(item.carbonLevel)) continue;
      if (_water.isNotEmpty && !_water.contains(item.waterLevel)) continue;
      if (!item.matches(q)) continue;
      final cal = resolver.resolve(item);
      final entry = FoodEntry(item, cal);
      if (!cal.hasData && !_includeNoData) {
        if (_states.isEmpty) noData.add(entry);
        continue;
      }
      if (_states.isNotEmpty && !_states.contains(cal.at(_month))) continue;
      main.add(entry);
    }
    sortBySeason(main, _month, language);
    sortBySeason(noData, _month, language);
    if (q.isNotEmpty) {
      // With a search, the best name match comes first ("riso" → Riso,
      // not Bietola); equal matches keep the season order.
      sortByRelevance(main, q);
      sortByRelevance(noData, q);
    }
    return (main: main, noData: noData);
  }

  /// Stable sort by search relevance (List.sort is not stable, so the
  /// season order is kept through the original index).
  static void sortByRelevance(List<FoodEntry> list, String normalizedQuery) {
    final ranked = [
      for (var i = 0; i < list.length; i++) (rank: list[i].item.searchRank(normalizedQuery), i: i, e: list[i]),
    ]..sort((a, b) => a.rank != b.rank ? a.rank.compareTo(b.rank) : a.i.compareTo(b.i));
    list
      ..clear()
      ..addAll(ranked.map((r) => r.e));
  }

  /// peak → early → in season → end → not grown → out → no data,
  /// then alphabetical in the active language.
  static void sortBySeason(List<FoodEntry> list, int month, AppLanguage lang) {
    list.sort((a, b) {
      final r = a.calendar.at(month).sortRank.compareTo(b.calendar.at(month).sortRank);
      if (r != 0) return r;
      return a.item.sortName(lang).compareTo(b.item.sortName(lang));
    });
  }
}

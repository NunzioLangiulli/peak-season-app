import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../data/food_repository.dart';
import '../data/seasonality_resolver.dart';
import '../models/app_enums.dart';
import 'home_controller.dart';
import 'library_controller.dart';
import 'settings_controller.dart';

extension HomeListsX on BuildContext {
  /// The filtered and sorted products of the month. [HomeController] returns
  /// the same object while nothing they depend on changes, so the widget is
  /// rebuilt only when the lists really differ.
  HomeLists watchHomeLists() {
    final db = read<FoodDatabase>();
    final home = read<HomeController>();
    final library = read<LibraryController>();
    final (resolver, language) = select<SettingsController, (SeasonalityResolver, AppLanguage)>(
      (s) => (s.resolver, s.language),
    );
    HomeLists lists() => home.computeLists(db: db, library: library, resolver: resolver, language: language);

    // both controllers decide the lists: listen to each of them
    select<LibraryController, HomeLists>((_) => lists());
    return select<HomeController, HomeLists>((_) => lists());
  }
}

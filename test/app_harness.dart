import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peak_season/data/food_repository.dart';
import 'package:peak_season/l10n/copy_service.dart';
import 'package:peak_season/main.dart';
import 'package:peak_season/screens/root_shell.dart';
import 'package:peak_season/theme/icon_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads texts, icons and database from the real assets.
FoodDatabase loadAssets() {
  CopyService.loadFromString(File('assets/data/ui_copy.json').readAsStringSync());
  IconService.loadFromString(File('assets/data/ui_config.json').readAsStringSync());
  return FoodRepository.parseDatabase(File('assets/data/database.json').readAsStringSync());
}

/// Opens the whole app in June, runs [body] with a context below the
/// providers, then closes it. [prefs]: saved settings and lists.
Future<void> withApp(
  WidgetTester tester,
  FoodDatabase db,
  Future<void> Function(BuildContext context) body, {
  Map<String, Object> prefs = const {},
  Size size = const Size(420, 900),
}) async {
  // no notification plugin on this platform: nothing to mock
  debugDefaultTargetPlatformOverride = TargetPlatform.linux;
  // the test font is much wider than the real one: smaller text fits again
  tester.platformDispatcher.textScaleFactorTestValue = 0.5;
  SharedPreferences.setMockInitialValues({'onboardingSeen': true, 'climateSetupDone': true, ...prefs});
  final saved = await SharedPreferences.getInstance();
  await tester.binding.setSurfaceSize(size);
  await tester.pumpWidget(PeakSeasonApp(prefs: saved, database: db, now: DateTime(2026, 6, 15)));
  await tester.pumpAndSettle();
  await body(tester.element(find.byType(RootShell)));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
  await tester.binding.setSurfaceSize(null);
  tester.platformDispatcher.clearTextScaleFactorTestValue();
  debugDefaultTargetPlatformOverride = null;
}

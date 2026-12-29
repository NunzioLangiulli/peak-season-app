import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'toggled.dart';

/// The user's personal tags on products: favourites ❤️, "I don't eat it"
/// 🚫 and shopping list 📋. Saved as lists of ids.
class LibraryController extends ChangeNotifier {
  LibraryController(this._prefs, {Set<String>? knownIds, Map<String, String> redirects = const {}})
      : _favorites = Set.unmodifiable(_prefs.getStringList(_kFav) ?? const <String>[]),
        _disliked = Set.unmodifiable(_prefs.getStringList(_kDisliked) ?? const <String>[]),
        _shopping = List.unmodifiable(_prefs.getStringList(_kShopping) ?? const <String>[]),
        _inCart = Set.unmodifiable(_prefs.getStringList(_kInCart) ?? const <String>[]),
        _custom = List.unmodifiable([
          for (final raw in _prefs.getStringList(_kCustom) ?? const <String>[]) ?CustomShoppingItem.tryDecode(raw),
        ]) {
    if (knownIds != null) _migrate(knownIds, redirects);
  }

  /// Products removed or merged in a new database: saved ids are moved to
  /// the product that replaces them (`metadata.id_redirects`), unknown ones
  /// are dropped, so no screen meets an id the database no longer has.
  void _migrate(Set<String> known, Map<String, String> redirects) {
    List<String> clean(Iterable<String> ids) => {
      for (final id in ids)
        if (known.contains(id)) id else if (known.contains(redirects[id])) redirects[id]!,
    }.toList();

    void migrate(Iterable<String> ids, void Function(List<String> ids) replace) {
      final cleaned = clean(ids);
      if (!listEquals(cleaned, ids.toList())) replace(cleaned);
    }

    migrate(_favorites, _setFavorites);
    migrate(_disliked, _setDisliked);
    migrate(_shopping, _setShopping);
    migrate(_inCart, _setInCart);
  }

  static const _kFav = 'favoriteIds';
  static const _kDisliked = 'dislikedIds';
  static const _kShopping = 'shoppingListIds';
  static const _kInCart = 'inCartIds';
  static const _kCustom = 'customShoppingItems';
  static const _kDoneCollapsed = 'shoppingDoneCollapsed';

  final SharedPreferences _prefs;

  // Every collection is immutable and replaced on each change (see
  // [toggled]): a widget that selects one is rebuilt only when it changes.
  Set<String> _favorites;
  Set<String> _disliked;
  List<String> _shopping;
  Set<String> _inCart;
  List<CustomShoppingItem> _custom;

  /// Favourite products.
  Set<String> get favoriteIds => _favorites;

  /// Products marked "I don't eat it".
  Set<String> get dislikedIds => _disliked;

  /// Products on the shopping list, by date added (most recent at the bottom).
  List<String> get shoppingListIds => _shopping;

  /// Products on the list already picked up.
  Set<String> get inCartIds => _inCart;

  /// Free-text items (anything that is not one of the app's products), so
  /// the list is the only place the user needs for the whole shopping.
  /// Kept apart from the products: notifications and storage tips use only
  /// the products.
  List<CustomShoppingItem> get customItems => _custom;

  bool isFavorite(String id) => _favorites.contains(id);
  bool isDisliked(String id) => _disliked.contains(id);
  bool isInShoppingList(String id) => _shopping.contains(id);
  bool isInCart(String id) => _inCart.contains(id);

  /// "Already got" section of the list folded (remembered between visits).
  bool get doneCollapsed => _prefs.getBool(_kDoneCollapsed) ?? false;

  void toggleDoneCollapsed() {
    _prefs.setBool(_kDoneCollapsed, !doneCollapsed);
    notifyListeners();
  }

  /// Adds a free-text item (ignored if empty or already on the list, to be bought).
  void addCustomItem(String text) {
    final t = text.trim();
    if (t.isEmpty || _custom.any((c) => !c.done && c.text.toLowerCase() == t.toLowerCase())) return;
    // two items added in the same instant still get different ids
    var stamp = DateTime.now().microsecondsSinceEpoch;
    while (_custom.any((c) => c.id == 'custom-$stamp')) {
      stamp++;
    }
    _setCustom([..._custom, CustomShoppingItem(id: 'custom-$stamp', text: t)]);
    notifyListeners();
  }

  void toggleCustomDone(String id) {
    if (!_custom.any((c) => c.id == id)) return;
    _setCustom([for (final c in _custom) c.id == id ? c.copyWith(done: !c.done) : c]);
    notifyListeners();
  }

  /// Removes a free-text item; returns its position, for "Undo".
  int removeCustomItem(String id) {
    final i = _custom.indexWhere((c) => c.id == id);
    if (i < 0) return -1;
    _setCustom([..._custom]..removeAt(i));
    notifyListeners();
    return i;
  }

  void insertCustomItem(int index, CustomShoppingItem item) {
    if (_custom.any((c) => c.id == item.id)) return;
    _setCustom([..._custom]..insert(index.clamp(0, _custom.length), item));
    notifyListeners();
  }

  /// A favourite cannot be "I don't eat it", and the other way round.
  void toggleFavorite(String id) {
    if (isDisliked(id)) _setDisliked(toggled(_disliked, id));
    _setFavorites(toggled(_favorites, id));
    notifyListeners();
  }

  void toggleDisliked(String id) {
    if (isFavorite(id)) _setFavorites(toggled(_favorites, id));
    _setDisliked(toggled(_disliked, id));
    notifyListeners();
  }

  void toggleInCart(String id) {
    if (!isInShoppingList(id)) return;
    _setInCart(toggled(_inCart, id));
    notifyListeners();
  }

  void toggleShopping(String id) =>
      isInShoppingList(id) ? removeFromShopping(id) : insertInShopping(_shopping.length, id);

  void insertInShopping(int index, String id) {
    if (isInShoppingList(id)) return;
    _setShopping([..._shopping]..insert(index.clamp(0, _shopping.length), id));
    notifyListeners();
  }

  void removeFromShopping(String id) {
    if (!isInShoppingList(id)) return;
    if (isInCart(id)) _setInCart(toggled(_inCart, id));
    _setShopping(_shopping.where((other) => other != id));
    notifyListeners();
  }

  /// Removes what is already in the cart from the list.
  void clearCompleted() {
    _setShopping(_shopping.where((id) => !isInCart(id)));
    _setInCart(const []);
    _setCustom(_custom.where((c) => !c.done));
    notifyListeners();
  }

  void clearShopping() {
    _setShopping(const []);
    _setInCart(const []);
    _setCustom(const []);
    notifyListeners();
  }

  void _setFavorites(Iterable<String> ids) => _save(_kFav, _favorites = Set.unmodifiable(ids));
  void _setDisliked(Iterable<String> ids) => _save(_kDisliked, _disliked = Set.unmodifiable(ids));
  void _setShopping(Iterable<String> ids) => _save(_kShopping, _shopping = List.unmodifiable(ids));
  void _setInCart(Iterable<String> ids) => _save(_kInCart, _inCart = Set.unmodifiable(ids));
  void _setCustom(Iterable<CustomShoppingItem> items) {
    _custom = List.unmodifiable(items);
    _save(_kCustom, _custom.map((c) => c.encode()));
  }

  void _save(String key, Iterable<String> values) => _prefs.setStringList(key, values.toList());
}

/// A free-text item of the shopping list ("Latte", "Pane"…), with its tick.
@immutable
class CustomShoppingItem {
  const CustomShoppingItem({required this.id, required this.text, this.done = false});

  final String id;
  final String text;
  final bool done;

  CustomShoppingItem copyWith({bool? done}) => CustomShoppingItem(id: id, text: text, done: done ?? this.done);

  String encode() => jsonEncode({'id': id, 'text': text, 'done': done});

  static CustomShoppingItem? tryDecode(String raw) {
    try {
      final m = jsonDecode(raw);
      if (m is! Map || m['id'] is! String || m['text'] is! String) return null;
      return CustomShoppingItem(id: m['id'] as String, text: m['text'] as String, done: m['done'] == true);
    } catch (_) {
      return null;
    }
  }
}

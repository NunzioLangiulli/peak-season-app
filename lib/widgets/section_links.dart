import 'package:material_ui/material_ui.dart';

/// Links from a "?" sheet to a section of the product page that is open
/// below it (glossary `section_links`). Provided by the product page; a
/// sheet opened elsewhere has none, so the words stay plain text.
class SectionLinks extends InheritedWidget {
  const SectionLinks({super.key, required this.canOpen, required this.open, required super.child});

  /// True when the product has that field and its section is visible.
  final bool Function(String field) canOpen;

  /// Opens the section of [field] if collapsed and scrolls to it.
  final void Function(String field) open;

  static SectionLinks? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<SectionLinks>();

  @override
  bool updateShouldNotify(SectionLinks oldWidget) => false;
}

/// A word of a help text that becomes a link.
typedef HelpLink = ({String word, VoidCallback onTap});

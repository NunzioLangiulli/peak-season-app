import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'section_links.dart';

/// Help text: paragraphs separated by blank lines, and "• " / "- " lines
/// shown as a bulleted list. [links]: words that open a section of the
/// product page (first occurrence of each, same style as the app's links).
class HelpText extends StatefulWidget {
  const HelpText(this.text, {super.key, this.links = const []});
  final String text;
  final List<HelpLink> links;

  @override
  State<HelpText> createState() => _HelpTextState();
}

class _HelpTextState extends State<HelpText> {
  static final _bullet = RegExp(r'^\s*[•\-–]\s+');
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  void _clear() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  /// [line] with the words of [pending] as tappable links (each used once).
  Widget _line(String line, TextStyle? style, List<HelpLink> pending) {
    final cs = Theme.of(context).colorScheme;
    final spans = <InlineSpan>[];
    var rest = line;
    while (true) {
      HelpLink? next;
      var at = -1;
      for (final l in pending) {
        final i = rest.indexOf(l.word);
        if (i >= 0 && (at < 0 || i < at)) (next, at) = (l, i);
      }
      if (next == null) break;
      pending.remove(next);
      final r = TapGestureRecognizer()..onTap = next.onTap;
      _recognizers.add(r);
      spans
        ..add(TextSpan(text: rest.substring(0, at)))
        ..add(
          TextSpan(
            text: next.word,
            recognizer: r,
            style: TextStyle(color: cs.primary, decoration: TextDecoration.underline),
          ),
        );
      rest = rest.substring(at + next.word.length);
    }
    if (spans.isEmpty) return Text(line, style: style);
    spans.add(TextSpan(text: rest));
    return Text.rich(TextSpan(children: spans), style: style);
  }

  @override
  Widget build(BuildContext context) {
    _clear();
    final pending = [...widget.links.where((l) => l.word.isNotEmpty)];
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(height: 1.45);
    final rows = <Widget>[];
    var afterBullet = false;
    for (final raw in widget.text.split('\n')) {
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        rows.add(const SizedBox(height: 8));
        afterBullet = false;
        continue;
      }
      final m = _bullet.firstMatch(line);
      if (m == null) {
        // a paragraph right after a list gets a little air
        if (afterBullet) rows.add(const SizedBox(height: 6));
        afterBullet = false;
        rows.add(_line(line, style, pending));
        continue;
      }
      afterBullet = true;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(top: 3, left: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 10),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: theme.colorScheme.primary, shape: BoxShape.circle),
                ),
              ),
              Expanded(child: _line(line.substring(m.end), style, pending)),
            ],
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
  }
}

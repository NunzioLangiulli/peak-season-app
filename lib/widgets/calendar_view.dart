import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/food_item.dart';
import '../models/season_state.dart';
import '../providers/home_controller.dart';
import '../theme/season_palette.dart';
import 'food_actions.dart';
import 'food_image.dart';

/// Width of the name column, shared by header and rows so that the 12
/// squares stay aligned with the month initials.
const double _nameColumnWidth = 118;
const EdgeInsets _rowPadding = EdgeInsets.symmetric(horizontal: 16);

/// MODE 3 — 12-month annual calendar.
class CalendarView extends StatelessWidget {
  const CalendarView({super.key, required this.entries, required this.bottomPadding, this.footer, this.listKey});

  /// Key of the scrolling list: a new key starts it from the top.
  final Key? listKey;

  final List<FoodEntry> entries;
  final double bottomPadding;

  /// Content at the bottom of the rows ("No Data for This Zone" section).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final month = context.select<HomeController, int>((h) => h.month);
    return LayoutBuilder(
      builder: (context, box) {
        // Months fixed from January to December; the pill moves to the month
        // chosen in the month slider at the top.
        final col = (box.maxWidth - _rowPadding.horizontal - _nameColumnWidth - 4) / 12;
        final left = _rowPadding.left + _nameColumnWidth + 2 + col * month;
        return Stack(
          children: [
            // A single vertical pill, from the initial in the header down to the
            // bottom of the rows, behind the dots.
            AnimatedPositioned(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              left: left + 1,
              width: col - 2,
              top: 4,
              bottom: 0,
              child: const MonthHighlightPill(),
            ),
            Column(
              children: [
                const CalendarMonthHeader(),
                Expanded(
                  child: CustomScrollView(
                    key: listKey,
                    slivers: [
                      const SliverToBoxAdapter(child: SizedBox(height: 4)),
                      SliverFixedExtentList.builder(
                        itemExtent: 46,
                        itemCount: entries.length,
                        itemBuilder: (context, i) => CalendarRow(entry: entries[i]),
                      ),
                      if (footer != null) SliverToBoxAdapter(child: footer),
                      SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Light green band, low opacity and with a slight glow, that
/// highlights the selected month's column (12-month view and product page).
class MonthHighlightPill extends StatelessWidget {
  const MonthHighlightPill({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cs.primary.withValues(alpha: dark ? 0.12 : 0.10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: cs.primary.withValues(alpha: dark ? 0.22 : 0.18), width: 0.8),
          boxShadow: [
            BoxShadow(color: cs.primary.withValues(alpha: dark ? 0.16 : 0.10), blurRadius: 10, spreadRadius: 0.5),
          ],
        ),
      ),
    );
  }
}

/// Name without the part in brackets ("Caco (Kaki)" → "Caco"), for the
/// compact 12-month view.
String compactName(String name) {
  final out = withoutBrackets(name);
  return out.isEmpty ? name : out;
}

/// Fixed header: the 12 initials from January to December, above the
/// vertical pill.
class CalendarMonthHeader extends StatelessWidget {
  const CalendarMonthHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final home = context.read<HomeController>();
    final month = context.select<HomeController, int>((h) => h.month);
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: _rowPadding.add(const EdgeInsets.only(top: 4, bottom: 4)),
      child: Row(
        children: [
          SizedBox(
            width: _nameColumnWidth,
            child: Text(
              s.monthName(month),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: cs.primary),
            ),
          ),
          Expanded(
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withValues(alpha: 0.06)
                    : cs.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Row(
                children: [
                  for (var m = 0; m < 12; m++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: m == month,
                        label: s.monthName(m),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            home.setMonth(m);
                          },
                          child: Center(
                            child: Text(
                              s.monthInitial(m),
                              style: TextStyle(
                                fontSize: m == month ? 12.5 : 11,
                                fontWeight: m == month || m == home.currentMonth
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: m == month ? cs.primary : cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CalendarRow extends StatelessWidget {
  const CalendarRow({super.key, required this.entry});
  final FoodEntry entry;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final month = context.select<HomeController, int>((h) => h.month);
    final item = entry.item;
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => FoodNavigation.openDetail(context, item),
      onLongPress: () => FoodNavigation.showQuickActions(context, item),
      child: Padding(
        padding: _rowPadding,
        child: Row(
          children: [
            SizedBox(
              width: _nameColumnWidth,
              child: Row(
                children: [
                  FoodThumb(item: item, size: 28, radius: 14),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      compactName(item.name.of(lang)),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                        height: 1.15,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (entry.calendar.isApproximate)
                    Text('≈', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: MonthSquares(calendar: entry.calendar, selected: month),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 12 circles, one per month. The selected month (above the vertical
/// pill drawn by the row's container) is larger, at full
/// brightness and with the "Growth" micro-icon if it is a season
/// phase; the other months are smaller, slightly dimmed dots,
/// without icon.
///
/// The circles are painted together by one [_MonthDotsPainter]: the 12-month
/// view has about 200 of them on screen, too many for a widget each.
class MonthSquares extends StatelessWidget {
  const MonthSquares({
    super.key,
    required this.calendar,
    required this.selected,
    this.height = 20,
    this.allIcons = false,
  });

  final SeasonCalendar calendar;
  final int selected;

  /// Maximum diameter of the selected month's circle (shrinks if the
  /// column is narrow).
  final double height;

  /// Every dot the same size with its micro-icon (product page calendar),
  /// instead of only the selected month.
  final bool allIcons;

  bool _isFull(int month) => allIcons || month == selected;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    return LayoutBuilder(
      builder: (context, c) {
        final col = c.maxWidth / 12;
        final d = (col - 3).clamp(8.0, height);
        final glyph = d * 0.74;
        return SizedBox(
          height: d + 6,
          child: _MonthDots(
            dots: [
              for (var m = 0; m < 12; m++)
                _Dot.of(calendar.at(m), b, diameter: _isFull(m) ? d : d * 0.78, dimmed: !_isFull(m)),
            ],
            child: Stack(
              children: [
                for (var m = 0; m < 12; m++)
                  if (_isFull(m) && calendar.at(m).hasIcon)
                    Positioned(
                      left: col * (m + 0.5) - glyph / 2,
                      top: (d + 6 - glyph) / 2,
                      child: SeasonGlyph(
                        state: calendar.at(m),
                        size: glyph,
                        color: SeasonPalette.onColor(calendar.at(m), b),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Look of a month's circle.
@immutable
class _Dot {
  const _Dot({required this.decoration, required this.diameter, required this.opacity});

  factory _Dot.of(SeasonState state, Brightness b, {required double diameter, required bool dimmed}) {
    final accent = SeasonPalette.accentBorder(state, b);
    return _Dot(
      decoration: BoxDecoration(
        color: SeasonPalette.color(state, b),
        shape: BoxShape.circle,
        border: accent == null ? null : Border.all(color: accent),
      ),
      diameter: diameter,
      opacity: dimmed ? 0.82 : 1,
    );
  }

  final BoxDecoration decoration;
  final double diameter;
  final double opacity;

  static _Dot lerp(_Dot a, _Dot b, double t) => _Dot(
    decoration: BoxDecoration.lerp(a.decoration, b.decoration, t)!,
    diameter: lerpDouble(a.diameter, b.diameter, t)!,
    // the dimming changes at once, only size and colour are animated
    opacity: b.opacity,
  );

  @override
  bool operator ==(Object other) =>
      other is _Dot && other.decoration == decoration && other.diameter == diameter && other.opacity == opacity;

  @override
  int get hashCode => Object.hash(decoration, diameter, opacity);
}

/// The 12 circles, animated when they change (new month or climate zone).
class _MonthDots extends ImplicitlyAnimatedWidget {
  const _MonthDots({required this.dots, required this.child}) : super(duration: const Duration(milliseconds: 200));

  final List<_Dot> dots;
  final Widget child;

  @override
  AnimatedWidgetBaseState<_MonthDots> createState() => _MonthDotsState();
}

class _MonthDotsState extends AnimatedWidgetBaseState<_MonthDots> {
  _DotsTween? _dots;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _dots = visitor(_dots, widget.dots, (value) => _DotsTween(begin: value as List<_Dot>)) as _DotsTween?;
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _MonthDotsPainter(_dots!.evaluate(animation)),
    child: widget.child,
  );
}

class _DotsTween extends Tween<List<_Dot>> {
  _DotsTween({super.begin});

  @override
  List<_Dot> lerp(double t) => [for (var i = 0; i < end!.length; i++) _Dot.lerp(begin![i], end![i], t)];
}

class _MonthDotsPainter extends CustomPainter {
  const _MonthDotsPainter(this.dots);
  final List<_Dot> dots;

  @override
  void paint(Canvas canvas, Size size) {
    final col = size.width / dots.length;

    void paintDot(int i, BoxDecoration decoration) {
      final d = dots[i].diameter;
      final painter = decoration.createBoxPainter();
      painter.paint(
        canvas,
        Offset(col * (i + 0.5) - d / 2, (size.height - d) / 2),
        ImageConfiguration(size: Size.square(d)),
      );
      painter.dispose();
    }

    // A dimmed circle without border only needs a more transparent colour.
    // With a border, fill and ring overlap: they must fade together, in one
    // layer for the whole row.
    final layered = <int>[];
    for (var i = 0; i < dots.length; i++) {
      final dot = dots[i];
      if (dot.opacity == 1) {
        paintDot(i, dot.decoration);
      } else if (dot.decoration.border == null) {
        paintDot(i, dot.decoration.copyWith(color: dot.decoration.color!.withValues(alpha: dot.opacity)));
      } else {
        layered.add(i);
      }
    }
    if (layered.isEmpty) return;
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..color = Color.from(alpha: dots[layered.first].opacity, red: 0, green: 0, blue: 0),
    );
    for (final i in layered) {
      paintDot(i, dots[i].decoration);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MonthDotsPainter old) => !listEquals(old.dots, dots);
}

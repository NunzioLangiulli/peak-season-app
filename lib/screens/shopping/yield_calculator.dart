import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../theme/icon_service.dart';
import '../../widgets/detail_parts.dart';
import '../../widgets/expandable.dart';

/// "Weight to Buy · Edible Yield": opens the two boxes that convert between
/// edible part and weight to buy. When all of the product is edible there is
/// nothing to convert, only the yield is shown.
class YieldCalculator extends StatefulWidget {
  const YieldCalculator({super.key, required this.ediblePercent});
  final double ediblePercent;

  @override
  State<YieldCalculator> createState() => _YieldCalculatorState();
}

class _YieldCalculatorState extends State<YieldCalculator> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final allEdible = widget.ediblePercent >= 100;
    final yieldText = s.edibleYield(allEdible ? 100 : widget.ediblePercent.round());
    // title and edible yield in the same style, one "?" at the end
    final label = TextWithHelp(
      allEdible ? yieldText : '${s.grossWeightCalc} · $yieldText',
      helpIds: const ['edible_portion'],
      style: theme.textTheme.labelLarge?.copyWith(color: cs.primary),
    );
    final title = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Row(
        children: [
          SlotIcon('shopping.weight_calculator', size: 19, color: cs.primary),
          const SizedBox(width: 6),
          Expanded(child: label),
          if (!allEdible) ExpandArrow(open: _open, color: cs.primary),
        ],
      ),
    );
    if (allEdible) return title;
    // open: title and boxes in one callout, since the boxes belong to the
    // title they expand from
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: EdgeInsets.only(bottom: _open ? 8 : 0),
      decoration: BoxDecoration(
        color: _open ? cs.onSurface.withValues(alpha: 0.05) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _open = !_open),
            child: title,
          ),
          Expandable(open: _open, child: _WeightBoxes(ediblePercent: widget.ediblePercent)),
        ],
      ),
    );
  }
}

/// Edible part <-> weight to buy, with the edible yield
/// (`nutrition_and_sustainability.edible_portion_percentage`). Both boxes can
/// be edited: from what a recipe needs to what to buy or, with the product
/// already bought, from its weight to the edible part.
class _WeightBoxes extends StatefulWidget {
  const _WeightBoxes({required this.ediblePercent});
  final double ediblePercent;

  @override
  State<_WeightBoxes> createState() => _WeightBoxesState();
}

class _WeightBoxesState extends State<_WeightBoxes> {
  late final _edible = TextEditingController(text: '500');
  late final _buy = TextEditingController(text: '${grossWeight(500, _pct)}');

  double get _pct => widget.ediblePercent.clamp(1, 100).toDouble();

  static double _num(String t) => double.tryParse(t.replaceAll(',', '.')) ?? 0;

  @override
  void dispose() {
    _edible.dispose();
    _buy.dispose();
    super.dispose();
  }

  void _fromEdible(String t) {
    final g = grossWeight(_num(t), _pct);
    _buy.text = g == 0 ? '' : '$g';
  }

  void _fromBuy(String t) {
    final e = edibleWeight(_num(t), _pct);
    _edible.text = e == 0 ? '' : '$e';
  }

  Widget _box(TextEditingController c, String label, ValueChanged<String> onChanged) => SizedBox(
    width: 108,
    child: TextField(
      controller: c,
      textAlign: TextAlign.center,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      onChanged: onChanged,
      style: const TextStyle(fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        // label on one line, centred over the value
        label: Text(label, maxLines: 1, softWrap: false),
        floatingLabelAlignment: FloatingLabelAlignment.center,
        suffixText: 'g',
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _box(_edible, s.netWeight, _fromEdible),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.swap_horiz_rounded, color: cs.primary),
          ),
          _box(_buy, s.grossToBuy, _fromBuy),
        ],
      ),
    );
  }
}

/// Gross weight to buy (rounded up to 10 g, "counter style").
int grossWeight(double netGrams, double ediblePercent) {
  if (netGrams <= 0 || ediblePercent <= 0) return 0;
  return ((netGrams * 100 / ediblePercent) / 10).ceil() * 10;
}

/// Edible part of a weight already bought (rounded to the gram).
int edibleWeight(double grossGrams, double ediblePercent) {
  if (grossGrams <= 0 || ediblePercent <= 0) return 0;
  return (grossGrams * ediblePercent / 100).round();
}

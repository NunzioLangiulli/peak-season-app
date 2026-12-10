import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peak_season/widgets/help_text.dart';

/// Words of a help text that open a section of the product page.
void main() {
  testWidgets('the link word is tappable, the rest of the text stays plain', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HelpText(
            'Some parts can be reused, as the Zero Waste section suggests.',
            links: [(word: 'Zero Waste', onTap: () => taps++)],
          ),
        ),
      ),
    );
    final rich = tester.widget<RichText>(find.byType(RichText).first);
    final spans = (rich.text as TextSpan).children!.cast<TextSpan>().first.children!.cast<TextSpan>();
    final link = spans.singleWhere((s) => s.text == 'Zero Waste');
    expect(link.style?.decoration, TextDecoration.underline);
    expect(spans.map((s) => s.text).join(), 'Some parts can be reused, as the Zero Waste section suggests.');
    expect(
      find.text('Some parts can be reused, as the Zero Waste section suggests.', findRichText: true),
      findsOneWidget,
    );
    await tester.tapOnText(find.textRange.ofSubstring('Zero Waste'));
    expect(taps, 1);
  });

  testWidgets('without links the text is a plain Text', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: HelpText('Plain text.'))));
    expect(find.text('Plain text.'), findsOneWidget);
  });
}

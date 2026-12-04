// v2.6 M12F, N07R: kets and bras are atomic inline tokens in every authored
// prose path, including Mastery 45's "Displayed input" evidence and Concept
// text (native and web), at narrow widths and enlarged text.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/mastery_2_presentation.dart';
import 'package:quantumquiz/widgets/latex_text.dart';
import 'package:quantumquiz/widgets/mastery_evidence_view.dart';
import 'package:quantumquiz/widgets/web_learning_text.dart';

final _token = RegExp('\\|\u2060?[^|⟩\\n]{1,24}⟩|⟨[^⟨|⟩\\n]{1,24}\\|');

/// For every RenderParagraph under [root]: the distinct line tops of each
/// ket/bra token (one entry per token), plus the paragraph line count.
List<({String token, int lines, bool oversized})> _tokenLines(
    WidgetTester tester, Finder root) {
  final out = <({String token, int lines, bool oversized})>[];
  for (final element in find
      .descendant(of: root, matching: find.byType(RichText))
      .evaluate()) {
    final p = element.renderObject! as RenderParagraph;
    final plain = p.text.toPlainText(includeSemanticsLabels: false);
    for (final m in _token.allMatches(plain)) {
      final boxes = p.getBoxesForSelection(
          TextSelection(baseOffset: m.start, extentOffset: m.end));
      final tops = {for (final b in boxes) b.top.roundToDouble()};
      // A token wider than the whole paragraph cannot sit on one line at
      // all; that is the oversized case, not a wrapping defect.
      final natural = boxes.fold<double>(0, (w, b) => w + b.right - b.left);
      out.add((
        token: m[0]!.replaceAll('\u2060', ''),
        lines: tops.length,
        oversized: natural > p.size.width + .5,
      ));
    }
  }
  return out;
}

Widget _host(Widget child, double width, double scale) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: SingleChildScrollView(child: child),
            ),
          ),
        ),
      ),
    );

void main() {
  group('keepPlainKetsTogether', () {
    test('kets, bras and inner spaces are protected', () {
      expect(
          keepPlainKetsTogether('becomes |01101⟩.'), 'becomes |\u206001101⟩.');
      expect(keepPlainKetsTogether('Labels are |q4 q3 q2 q1 q0⟩.'),
          'Labels are |\u2060q4\u00A0q3\u00A0q2\u00A0q1\u00A0q0⟩.');
      expect(keepPlainKetsTogether('the bra ⟨q1 q0| here'),
          'the bra ⟨q1\u00A0q0| here');
      expect(keepPlainKetsTogether('overlap ⟨0|1⟩'), 'overlap ⟨0|\u20601⟩');
    });

    test('absolute values and ordinary bars are untouched', () {
      expect(keepPlainKetsTogether('|a|² + |b|² = 1'), '|a|² + |b|² = 1');
      expect(keepPlainKetsTogether('no kets | here'), 'no kets | here');
    });

    test('is idempotent', () {
      const s = 'Labels are |q4 q3 q2 q1 q0⟩ and ⟨0|1⟩.';
      expect(keepPlainKetsTogether(keepPlainKetsTogether(s)),
          keepPlainKetsTogether(s));
    });

    test('LatexText protects prose by default (shared boundary)', () {
      expect(const LatexText(math: 'x').keepKetsTogether, isTrue);
    });
  });

  final m45 = requireMasteryPresentation('every_control_matters');

  for (final web in [false, true]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
          'M45 evidence keeps every ket whole '
          '(${web ? 'web' : 'native'}, ${scale}x)', (tester) async {
        var tokensSeen = 0;
        var wrappedParagraphs = 0;
        for (var width = 200.0; width <= 520; width += 8) {
          await tester.pumpWidget(_host(
              MasteryEvidenceView(
                  key: const ValueKey('ev'),
                  presentation: m45,
                  webLearning: web),
              width,
              scale));
          await tester.pump();
          final lines = _tokenLines(tester, find.byKey(const ValueKey('ev')));
          tokensSeen += lines.where((t) => !t.oversized).length;
          for (final t in lines.where((t) => !t.oversized)) {
            expect(t.lines, 1,
                reason: '${t.token} split at width $width (${scale}x)');
          }
          // Ordinary prose still wraps naturally at narrow widths.
          for (final e in find
              .descendant(
                  of: find.byKey(const ValueKey('ev')),
                  matching: find.byType(RichText))
              .evaluate()) {
            final p = e.renderObject! as RenderParagraph;
            if (p
                    .getBoxesForSelection(TextSelection(
                        baseOffset: 0,
                        extentOffset: p.text.toPlainText().length))
                    .map((b) => b.top.roundToDouble())
                    .toSet()
                    .length >
                1) {
              wrappedParagraphs++;
            }
          }
        }
        // The displayed-input and label kets were actually checked, and the
        // narrow widths really wrapped the surrounding prose.
        expect(tokensSeen, greaterThan(0));
        expect(wrappedParagraphs, greaterThan(0));
      });
    }
  }

  testWidgets('control: without the rule the M45 ket does split',
      (tester) async {
    const raw =
        '|00101⟩ satisfies the condition and becomes |01101⟩. Labels are |q4 q3 q2 q1 q0⟩.';
    var splits = 0;
    for (var width = 200.0; width <= 520; width += 8) {
      await tester.pumpWidget(_host(
          const Text(raw, key: ValueKey('raw'), style: TextStyle(fontSize: 16)),
          width,
          1.3));
      splits += _tokenLines(tester, find.byKey(const ValueKey('raw')))
          .where((t) => t.lines > 1)
          .length;
    }
    expect(splits, greaterThan(0));
  });

  testWidgets('web plain prose keeps the authored words for screen readers',
      (tester) async {
    const text = 'Labels are |q4 q3 q2 q1 q0⟩.';
    await tester.pumpWidget(_host(
        const WebLearningText(text, role: WebLearningTextRole.evidence),
        300,
        1));
    expect(tester.getSemantics(find.byType(Text)).label, text);
  });
}

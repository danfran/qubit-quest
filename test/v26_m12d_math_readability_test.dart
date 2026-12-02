// v2.6 M12D: readable mathematics in native prose (M12C-N05, N06), kets
// that never break across lines (N07), and a visible cue on dense state
// expressions that scroll sideways (N04).
//
// Sizing uses real MathJax output (test/fixtures/mathjax, captured from the
// bundled flutter_tex MathJax). The native paths used to squeeze each whole
// inline formula into one line height, so a tall formula (Lesson 69's
// 1/√8(…), 1.45 em) shrank its glyphs and a short one grew; they now size
// formulas in MathJax em units at the prose size.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/qq_levels.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/sandbox_circuit_persistence.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/widgets/latex_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _fixture(String name) =>
    File('test/fixtures/mathjax/$name.svg').readAsStringSync();

double _intrinsicHeight(String svg) => double.parse(
    RegExp(r'''viewBox=["']\s*[-\d.]+\s+[-\d.]+\s+[\d.]+\s+([\d.]+)''')
        .firstMatch(svg)!
        .group(1)!);

Future<Size> _pictureSize(WidgetTester tester, String svg,
    {double? mathFontSize, double logicalHeight = 14}) async {
  await tester.pumpWidget(Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: LatexSvgPicture(
        key: const ValueKey('picture'),
        svg: svg,
        logicalHeight: logicalHeight,
        mathFontSize: mathFontSize,
        color: Colors.white,
      ),
    ),
  ));
  return tester.getSize(find.byKey(const ValueKey('picture')));
}

Future<void> _setView(WidgetTester tester, Size size,
    {double textScale = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  group('formula sizing (N05/N06)', () {
    const fontSize = 14.0;
    const fixtures = ['ket', 'sdag', 'cys_inverse', 'l69_goal'];

    testWidgets('em sizing gives every formula the prose glyph size',
        (tester) async {
      for (final name in fixtures) {
        final svg = _fixture(name);
        final size = await _pictureSize(tester, svg, mathFontSize: fontSize);
        // One MathJax em (1000 viewBox units) is exactly the font size.
        final em = size.height / _intrinsicHeight(svg) * 1000;
        expect(em, closeTo(fontSize, .01), reason: name);
      }
    });

    testWidgets('a ket keeps its previous size', (tester) async {
      final svg = _fixture('ket');
      final before = await _pictureSize(tester, svg); // fixed line height
      final after = await _pictureSize(tester, svg, mathFontSize: fontSize);
      expect(after.height, closeTo(before.height, .01));
    });

    testWidgets('Lesson 69: the 1/√8 formula is no longer shrunk',
        (tester) async {
      final svg = _fixture('l69_goal');
      final squeezed = await _pictureSize(tester, svg); // the M12C state
      final emBefore = squeezed.height / _intrinsicHeight(svg) * 1000;
      final now = await _pictureSize(tester, svg, mathFontSize: fontSize);
      final emNow = now.height / _intrinsicHeight(svg) * 1000;
      expect(emBefore, lessThan(10)); // ~9.6 px glyphs: the defect
      expect(emNow, closeTo(fontSize, .01));
      // The formula still fits a phone's goal line (≈330 dp).
      expect(now.width, lessThan(330));
    });

    testWidgets('native prose paths opt into em sizing', (tester) async {
      await _setView(tester, const Size(411, 914), textScale: 1.3);
      const style = TextStyle(fontSize: 15, color: Colors.white);
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: MathAwareText(r'Prepare \(\frac{1}{\sqrt{8}}\) now.',
              style: style),
        ),
      ));
      final latex = tester.widget<LatexText>(find.byType(LatexText));
      expect(latex.mathFontSize, 15);
      expect(latex.keepKetsTogether, isTrue);
      // Prose follows the system text scale like the formulas do.
      expect(latex.textStyle!.fontSize, closeTo(15 * 1.3, .001));
    });

    testWidgets('the Lesson 69 goal banner uses em-sized formulas',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await _setView(tester, const Size(1280, 800));
      final level = getJourneyLessonById(69)! as ComposerLevel;
      expect(level.taskDescription, contains(r'\frac{1}{\sqrt{8}}'));
      await tester.pumpWidget(MaterialApp(
        home: QuantumComposer(
          activityDomain: NumericActivityDomain.journey,
          levelId: 69,
          level: level,
          onLevelUnlocked: null,
        ),
      ));
      await tester.pumpAndSettle();
      final goal = tester
          .widgetList<LatexText>(find.byType(LatexText))
          .where((w) => w.math == level.taskDescription)
          .single;
      expect(goal.mathFontSize, goal.inlineMathHeight);
      expect(goal.keepKetsTogether, isTrue);
    });
  });

  group('kets stay whole (N07)', () {
    test('a ket label is joined and its spaces do not break', () {
      expect(keepPlainKetsTogether('labels read |q1 q0⟩ here'),
          'labels read |⁠q1 q0⟩ here');
      // Prose spaces are untouched, and absolute values are not kets.
      expect(keepPlainKetsTogether('|a|² + |b|² = 1'), '|a|² + |b|² = 1');
    });

    testWidgets('at every width the ket lies on a single line', (tester) async {
      const prose = 'The basis labels read |q1 q0⟩ in this lesson';
      const ket = '|q1 q0⟩';
      Future<Set<double>> ketLineTops(String text, double width) async {
        await tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: Text(text,
                  key: const ValueKey('t'),
                  style: const TextStyle(fontSize: 10)),
            ),
          ),
        ));
        final p = tester.renderObject<RenderParagraph>(find.descendant(
            of: find.byKey(const ValueKey('t')),
            matching: find.byType(RichText)));
        final plain = p.text.toPlainText();
        final start = plain.indexOf('|');
        final end = plain.indexOf('⟩') + 1;
        return {
          for (final b in p.getBoxesForSelection(
              TextSelection(baseOffset: start, extentOffset: end)))
            b.top,
        };
      }

      var unprotectedBreaks = 0;
      // Widths from "just wider than the ket" to one long line (the test
      // font is 10 px per character).
      for (var chars = ket.length + 1; chars <= prose.length; chars++) {
        final width = chars * 10.0 + 1;
        if ((await ketLineTops(prose, width)).length > 1) unprotectedBreaks++;
        expect(await ketLineTops(keepPlainKetsTogether(prose), width),
            hasLength(1),
            reason: 'ket split at width $width');
      }
      // The control shows the defect really occurs without the fix.
      expect(unprotectedBreaks, greaterThan(0));
    });

    testWidgets('plain prose keeps its original words for screen readers',
        (tester) async {
      const text = 'Labels read |q1 q0⟩.';
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: MathAwareText(text, style: TextStyle())),
      ));
      expect(tester.getSemantics(find.byType(Text)).label, text);
    });
  });

  group('dense state expression cue (N04)', () {
    Future<void> pumpSandbox(WidgetTester tester, int qubits,
        void Function(QuantumCircuit c) build) async {
      SharedPreferences.setMockInitialValues({});
      await _setView(tester, const Size(411, 914));
      final base = createSandboxComposerLevel(qubits);
      final level = ComposerLevel(
        taskDescription: base.taskDescription,
        numQubits: qubits,
        initialQubitsStateStr: '0' * qubits,
        initialQubitsState: ComposerLevel.getZeroStateVector(qubits),
        availableGates: base.availableGates,
        solutionFinalVector: const [],
        preInsertedGates: build,
      );
      await tester.pumpWidget(MaterialApp(
        home: QuantumComposer(
          activityDomain: NumericActivityDomain.journey,
          levelId: -1,
          level: level,
          onLevelUnlocked: null,
        ),
      ));
      await tester.pumpAndSettle();
      final intro = find.text('Start Composing');
      if (intro.evaluate().isNotEmpty) {
        await tester.tap(intro);
        await tester.pumpAndSettle();
      }
    }

    Finder bar() => find.byKey(const ValueKey('state-expression-scrollbar'));
    Finder fade() =>
        find.byKey(const ValueKey('state-expression-overflow-fade'));

    testWidgets('a dense 5-qubit state shows a scrollbar and a fade',
        (tester) async {
      await pumpSandbox(tester, 5, (c) {
        for (var q = 0; q < 5; q++) {
          c.insertSinglePlacedGateAt(
              Gate.fromIdentifier(SelectedGateType.hadamard), 0, q);
        }
        c.insertSinglePlacedGateAt(
            Gate.fromIdentifier(SelectedGateType.t), 1, 0);
      });
      final scroll =
          find.byKey(const ValueKey('state-expression-horizontal-scroll'));
      await tester.ensureVisible(scroll.first);
      await tester.pumpAndSettle();
      expect(tester.widget<Scrollbar>(bar()).thumbVisibility, isTrue);
      expect(fade(), findsWidgets);

      // A sideways drag scrolls the expression, not the page.
      final page = tester.state<ScrollableState>(find
          .descendant(
              of: find.byKey(const ValueKey('portrait-composer-page-scroll')),
              matching: find.byType(Scrollable))
          .first);
      final pageBefore = page.position.pixels;
      final position = tester
          .state<ScrollableState>(find
              .descendant(of: scroll.first, matching: find.byType(Scrollable))
              .first)
          .position;
      await tester.drag(scroll.first, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(0));
      expect(page.position.pixels, pageBefore);

      // At the end of the expression the fade goes; the last term is there.
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(fade(), findsNothing);
      expect(tester.widget<Scrollbar>(bar()).thumbVisibility, isTrue);
      final text = tester
          .widget<RichText>(
              find.byKey(const ValueKey('current-state-rich-text')))
          .text
          .toPlainText();
      expect(text, contains('|11111⟩'));
    });

    testWidgets('a short state shows neither', (tester) async {
      await pumpSandbox(tester, 1, (_) {});
      final scroll =
          find.byKey(const ValueKey('state-expression-horizontal-scroll'));
      await tester.ensureVisible(scroll.first);
      await tester.pumpAndSettle();
      expect(bar(), findsNothing);
      expect(fade(), findsNothing);
    });
  });
}

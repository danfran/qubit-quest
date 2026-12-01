// v2.6 M12B (M12A-D04, M12A-D08): native introductions, hints, mystery
// cards and concept-check callouts typeset their formulas instead of
// printing TeX, and assistive technology hears the formula in words.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/mastery_2_catalogue.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/qq_levels.dart';
import 'package:quantumquiz/screens/learning_flow_widgets.dart';
import 'package:quantumquiz/screens/mcq_screen.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/utils/math_speech.dart';
import 'package:quantumquiz/widgets/latex_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _rawTex = RegExp(r'\\\(|\\\)|\\\[|\\\]|\\frac|\\sqrt|\\rangle|\$');

/// Every visible text run on screen.
List<String> _visibleText(WidgetTester tester) => [
      for (final w in tester.widgetList(find.byType(RichText)))
        (w as RichText).text.toPlainText(includePlaceholders: false),
    ];

void _expectNoRawTex(WidgetTester tester, String where) {
  for (final text in _visibleText(tester)) {
    expect(_rawTex.hasMatch(text), isFalse,
        reason: '$where shows raw TeX: "$text"');
  }
}

Future<void> _setSize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('speech for formulas', () {
    test('keeps signs, kets, fractions and imaginary coefficients', () {
      expect(mathSpeech(r'(|00\rangle+|11\rangle)/\sqrt{2}'),
          '(ket 0 0 plus ket 1 1) over square root of 2');
      expect(mathSpeech(r'\tfrac{1}{\sqrt{2}}(|0\rangle - i|1\rangle)'),
          '1 over square root of 2 (ket 0 minus i ket 1)');
      expect(mathSpeech(r'|{-}i\rangle'), 'ket minus i');
      expect(mathSpeech(r'e^{i\phi}'), 'e to the power i phi');
      expect(mathSpeech(r'q_3\;\mapsto\;q_3\oplus(q_0\cdot q_2\cdot\overline{q_4})'),
          'q 3 maps to q 3 XOR (q 0 times q 2 times not q 4)');
      expect(mathSpeech(r'R_z(\theta)'), 'R z (theta)');
    });

    test('mixed prose keeps its words and never exposes TeX', () {
      final spoken = mixedTextSpeech(
          r'Prepare \((|00\rangle+|11\rangle)/\sqrt{2}\) from |00⟩.');
      expect(spoken,
          'Prepare (ket 0 0 plus ket 1 1) over square root of 2 from |00⟩.');
      expect(spoken.contains(r'\'), isFalse);
    });

    test('every authored formula in Journey and Mastery is spoken without TeX',
        () {
      final fields = <String>[];
      void collect(QQLevel l) => fields.addAll([
            l.taskDescription,
            for (final f in [
              l.conceptIntro,
              l.solutionExplanation,
              l.mysteryText,
              l.discoveryText,
              l.keyInsight,
            ])
              if (f != null) f,
            ...?l.hints,
          ]);
      for (var i = 1; i <= ProgressionRules.guidedDiscoveryLevelCount; i++) {
        final l = getJourneyLessonById(i);
        if (l != null) collect(l);
      }
      for (final d in mastery2Catalogue.orderedDefinitions) {
        collect(d.levelDefinition);
      }
      final withMath = fields.where(containsDelimitedMath).toList();
      expect(withMath, isNotEmpty);
      for (final f in withMath) {
        final spoken = mixedTextSpeech(f);
        expect(spoken.contains(r'\'), isFalse, reason: f);
        expect(spoken.contains('{'), isFalse, reason: f);
      }
    });
  });

  testWidgets('MathAwareText leaves prose as plain Text', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: MathAwareText('Flip q0.', style: TextStyle(fontSize: 14))));
    expect(find.text('Flip q0.'), findsOneWidget);
    expect(find.byType(LatexText), findsNothing);
  });

  group('native Composer "Before You Start"', () {
    for (final (id, levelId, level) in [
      ('J63', 63, getJourneyLessonById(63)),
      ('J67', 67, getJourneyLessonById(67)),
      (
        'M44',
        44,
        mastery2Catalogue.orderedDefinitions
            .singleWhere((d) => d.displayOrder == 44)
            .levelDefinition
      ),
    ]) {
      testWidgets('$id intro is typeset and spoken', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await _setSize(tester, const Size(411, 914));
        final handle = tester.ensureSemantics();
        final composer = level! as ComposerLevel;
        expect(containsDelimitedMath(composer.conceptIntro!), isTrue);
        await tester.pumpWidget(MaterialApp(
          home: QuantumComposer(
            activityDomain: NumericActivityDomain.journey,
            levelId: levelId,
            level: composer,
            onLevelUnlocked: null,
          ),
        ));
        await tester.pumpAndSettle();
        expect(find.text('Before You Start'), findsOneWidget);
        final intro = find.descendant(
            of: find.byType(Dialog), matching: find.byType(LatexText));
        expect(intro, findsOneWidget);
        _expectNoRawTex(tester, '$id intro');
        final label = tester.getSemantics(intro).label;
        expect(label, mixedTextSpeech(composer.conceptIntro!));
        expect(label.contains(r'\'), isFalse);
        handle.dispose();
      });
    }
  });

  testWidgets('J61 concept check intro and explanation are typeset',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _setSize(tester, const Size(411, 914));
    final level = getJourneyLessonById(61)! as ConceptCheckLevel;
    await tester.pumpWidget(MaterialApp(
      home: McqScreen(levelId: -1, level: level, onLevelUnlocked: null),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(LatexText), findsWidgets);
    _expectNoRawTex(tester, 'J61');
  });

  for (final id in [64, 66]) {
    testWidgets('J$id mystery card is typeset', (tester) async {
      await _setSize(tester, const Size(411, 914));
      final level = getJourneyLessonById(id)!;
      expect(containsDelimitedMath(level.mysteryText!), isTrue);
      await tester.pumpWidget(MaterialApp(home: MysteryPanel(level: level)));
      await tester.pumpAndSettle();
      expect(find.byType(LatexText), findsOneWidget);
      _expectNoRawTex(tester, 'J$id mystery');
    });
  }
}

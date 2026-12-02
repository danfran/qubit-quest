// v2.6 M12D (M12C-N01, M12C-N03): the native Check Result explanation is
// rendered in full — never ellipsised to a line budget — on phones and
// tablets, in both orientations and at enlarged text, and it names only
// interface parts that exist on the platform.
//
// These are interaction tests: the genuine Lesson 3 and Mastery 45 levels,
// gates dragged from the real palette with a pointer, and the real Check
// Result button. Completeness is asserted on the laid-out paragraph (no
// line limit, no ellipsis, did not exceed its lines, the last character's
// glyph box lies inside the paragraph) and on screen (after scrolling, the
// last character is inside the viewport), not merely on the widget tree's
// text.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/composer_check_feedback.dart';
import 'package:quantumquiz/models/mastery_2_catalogue.dart';
import 'package:quantumquiz/models/mastery_challenge_catalogue.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/qq_levels.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/level_ui_router.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/screens/web_exercise_workspace.dart';
import 'package:quantumquiz/widgets/circuit_layout_metrics.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _phonePortrait = Size(411, 914);
const _phoneLandscape = Size(914, 411);
const _tabletLandscape = Size(1280, 800);
const _tabletPortrait = Size(800, 1280);
const _smallPhone = Size(360, 640);

ComposerLevel get _lesson3 => getJourneyLessonById(3)! as ComposerLevel;

MasteryChallengeDefinition get _m45 => mastery2Catalogue.orderedDefinitions
    .singleWhere((d) => d.semanticId == 'every_control_matters');

ComposerLevel get _mastery45 => _m45.levelDefinition as ComposerLevel;

Future<void> _pump(
  WidgetTester tester,
  ComposerLevel level, {
  required Size size,
  bool mastery = false,
  double textScale = 1,
}) async {
  SharedPreferences.setMockInitialValues({});
  debugQuantumComposerCircuitScale = 1.0;
  addTearDown(() => debugQuantumComposerCircuitScale = null);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // Launched as the app launches them (home_page / LevelUIRouter).
  await tester.pumpWidget(MaterialApp(
    home: mastery
        ? LevelUIRouter.buildLevelUI(
            level: level,
            levelId: _m45.displayOrder,
            masteryChallenge: _m45,
            onLevelUnlocked: (_) {},
          )
        : QuantumComposer(
            activityDomain: NumericActivityDomain.journey,
            levelId: 3,
            level: level,
            onLevelUnlocked: (_) {},
          ),
  ));
  await tester.pumpAndSettle();
  for (final dismiss in ['Got it', 'Start Composing']) {
    final button = find.text(dismiss);
    if (button.evaluate().isNotEmpty) {
      await tester.tap(button.first);
      await tester.pumpAndSettle();
    }
  }
}

Offset _slotCentre(WidgetTester tester, int qubit, int column) {
  final surface = find.byKey(const ValueKey('circuit-interaction-surface'));
  final box = tester.renderObject<RenderBox>(find
      .descendant(of: surface, matching: find.byType(GestureDetector))
      .first);
  return box.localToGlobal(Offset(
    CircuitLayoutMetrics.padding +
        column * CircuitLayoutMetrics.gateSpacing +
        CircuitLayoutMetrics.gateSpacing / 2,
    CircuitLayoutMetrics.wireCenterY(qubit),
  ));
}

/// A real pointer drag of [type] from its palette tile onto [qubit].
Future<void> _dragGate(
    WidgetTester tester, SelectedGateType type, int qubit, int column) async {
  final tile = find.byKey(ValueKey('palette-gate-drag-${type.name}'));
  await tester.ensureVisible(tile);
  await tester.pumpAndSettle();
  final surface = find.byKey(const ValueKey('circuit-interaction-surface'));
  await tester.ensureVisible(surface);
  await tester.pumpAndSettle();
  // A tall task panel can leave only part of a 5-qubit circuit visible
  // (Mastery 45 on a landscape phone): scroll the circuit's own view until
  // the target wire is on screen, as a learner would, then drop.
  final visible = tester.getRect(surface);
  var to = _slotCentre(tester, qubit, column);
  if (!visible.contains(to)) {
    final canvas = find
        .descendant(of: surface, matching: find.byType(GestureDetector))
        .first;
    final scrollables =
        find.ancestor(of: canvas, matching: find.byType(Scrollable));
    for (final element in scrollables.evaluate()) {
      final state = (element as StatefulElement).state as ScrollableState;
      if (state.position.axis != Axis.vertical) continue;
      final position = state.position;
      final delta = to.dy - visible.center.dy;
      position.jumpTo((position.pixels + delta)
          .clamp(position.minScrollExtent, position.maxScrollExtent));
      await tester.pumpAndSettle();
      to = _slotCentre(tester, qubit, column);
      if (tester.getRect(surface).contains(to)) break;
    }
  }
  expect(tester.getRect(surface).contains(to), isTrue,
      reason: 'q$qubit could not be brought on screen');
  final start = tester.getCenter(tile);
  final gesture = await tester.startGesture(start);
  await tester.pump(const Duration(milliseconds: 50));
  for (var i = 1; i <= 6; i++) {
    await gesture.moveTo(Offset.lerp(start, to, i / 6)!);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

Future<void> _check(WidgetTester tester) async {
  final button = find.text('Check Result').first;
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}

/// Asserts that [expectedMessage] is laid out completely and that its last
/// character can be brought on screen by normal scrolling.
Future<void> _expectCompleteFeedback(
    WidgetTester tester, String expectedMessage) async {
  final feedback = find.descendant(
    of: find.byKey(const ValueKey('composer-check-feedback')),
    matching: find.byType(RichText),
  );
  expect(feedback, findsOneWidget);
  final paragraph = tester.renderObject<RenderParagraph>(feedback);
  final text = paragraph.text.toPlainText();
  // Native shows the shared message under its "Not yet" title, without the
  // "Not quite yet" lead-in; everything after it must be present.
  final body =
      expectedMessage.replaceFirst(RegExp(r'^Not quite yet[.:]\s*'), '');
  expect(text, startsWith('Not yet: '));
  expect(text, endsWith(body));
  expect(paragraph.maxLines, isNull, reason: 'no line budget');
  expect(paragraph.overflow, isNot(TextOverflow.ellipsis));
  expect(paragraph.didExceedMaxLines, isFalse);

  // The final glyph lies inside the paragraph's laid-out box.
  final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: text.length - 1, extentOffset: text.length));
  expect(boxes, isNotEmpty);
  final last = boxes.last.toRect();
  expect(last.bottom, lessThanOrEqualTo(paragraph.size.height + 0.5));
  expect(last.right, lessThanOrEqualTo(paragraph.size.width + 0.5));
  // More than the old two-line budget was needed for these messages.
  expect(paragraph.size.height,
      greaterThan(2 * paragraph.preferredLineHeight + 1));

  // On screen: scroll it into view; the last glyph is inside the window
  // and not clipped by an ancestor.
  await tester.ensureVisible(feedback);
  await tester.pumpAndSettle();
  final globalLast =
      MatrixUtils.transformRect(paragraph.getTransformTo(null), last);
  final window = Offset.zero & tester.view.physicalSize;
  expect(window.contains(globalLast.center), isTrue,
      reason: 'last word at $globalLast is off screen');
  expect(tester.takeException(), isNull);
}

void main() {
  group('Lesson 3: one X (constraint explanation)', () {
    for (final (label, size, scale) in const [
      ('phone portrait', _phonePortrait, 1.0),
      ('phone landscape', _phoneLandscape, 1.0),
      ('tablet landscape', _tabletLandscape, 1.0),
      ('tablet portrait', _tabletPortrait, 1.0),
      ('small phone, 1.3× text', _smallPhone, 1.3),
    ]) {
      testWidgets(label, (tester) async {
        final level = _lesson3;
        await _pump(tester, level, size: size, textScale: scale);
        await _dragGate(tester, SelectedGateType.x, 0, 0);
        await _check(tester);
        // The message the genuine evaluator produces for this circuit.
        final circuit = QuantumCircuit(currentLevel: level)
          ..insertSingleGateWithOutcome(
              Gate.fromIdentifier(SelectedGateType.x), 0, 0)
          ..runSimulation();
        final expected =
            composerCheckFailureMessage(level, level.evaluateCircuit(circuit));
        expect(expected, contains('more than one gate'));
        await _expectCompleteFeedback(tester, expected);
        expect(
            find.textContaining('Build a longer route that still ends at '
                'the target.'),
            findsOneWidget);
      });
    }
  });

  // Phone landscape is covered by Lesson 3 above. Mastery 45 on a
  // landscape phone is not used here: its task panel leaves the 5-qubit
  // circuit too short to show q3 (M12D finding M12D-N12, reported for
  // M12E; out of M12D scope).
  group('Mastery 45: X on q3 (displayed input only)', () {
    for (final (label, size, scale) in const [
      ('phone portrait', _phonePortrait, 1.0),
      ('tablet landscape', _tabletLandscape, 1.0),
      ('small phone, 1.3× text', _smallPhone, 1.3),
    ]) {
      testWidgets(label, (tester) async {
        final level = _mastery45;
        await _pump(tester, level, size: size, mastery: true, textScale: scale);
        await _dragGate(tester, SelectedGateType.x, 3, 0);
        await _check(tester);
        final circuit = QuantumCircuit(currentLevel: level)
          ..insertSingleGateWithOutcome(
              Gate.fromIdentifier(SelectedGateType.x), 0, 3)
          ..runSimulation();
        final result = level.evaluateCircuit(circuit);
        expect(result.stateMatches, isTrue);
        final expected = composerCheckFailureMessage(level, result);
        expect(expected, endsWith('not only the one shown.'));
        await _expectCompleteFeedback(tester, expected);
      });
    }
  });

  testWidgets('feedback is announced as a live region', (tester) async {
    await _pump(tester, _lesson3, size: _phonePortrait);
    await _dragGate(tester, SelectedGateType.x, 0, 0);
    await _check(tester);
    final semantics = tester
        .getSemantics(find.byKey(const ValueKey('composer-check-feedback')));
    expect(semantics.flagsCollection.isLiveRegion, isTrue);
    expect(semantics.label, contains('Build a longer route'));
  });

  group('terminology (N03)', () {
    test('no failure message names a web-only "Results" section', () {
      final checked = <String>{};
      void checkLevel(QQLevel? l, String id) {
        if (l is! ComposerLevel) return;
        final circuit = QuantumCircuit(currentLevel: l)..runSimulation();
        final result = l.evaluateCircuit(circuit);
        if (result.success) return;
        final message = composerCheckFailureMessage(l, result);
        checked.add(message);
        expect(message.contains('Results'), isFalse, reason: id);
        expect(ExerciseCheckFeedback.failure(l, result).message, message,
            reason: 'web and native share one message ($id)');
      }

      for (var i = 1; i <= ProgressionRules.guidedDiscoveryLevelCount; i++) {
        checkLevel(getJourneyLessonById(i), 'J$i');
      }
      for (final d in mastery2Catalogue.orderedDefinitions) {
        checkLevel(d.levelDefinition, d.semanticId);
      }
      // Exact-state, physical-state and operator explanations all occur.
      expect(checked.length, greaterThanOrEqualTo(3));
    });

    test('state mismatch asks to compare with the target state', () {
      final level = _lesson3;
      final circuit = QuantumCircuit(currentLevel: level);
      for (var i = 0; i < 2; i++) {
        circuit.insertSingleGateWithOutcome(
            Gate.fromIdentifier(SelectedGateType.x), i, 0);
      }
      circuit.runSimulation();
      expect(composerCheckFailureMessage(level, level.evaluateCircuit(circuit)),
          contains('Compare your current state with the target state'));
    });
  });
}

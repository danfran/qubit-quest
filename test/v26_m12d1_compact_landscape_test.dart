// v2.6 M12D.1 (M12D-N12): on short landscape phones the native Composer
// uses a compact-height layout — the stacked page, scrolling vertically,
// with the gate palette pinned beneath it — whenever the two-column
// landscape layout cannot give the circuit its natural drawing height.
//
// These are interaction tests on the genuine Mastery 45 and Lesson 71
// levels (Lesson 71 with its authored fixed prefix): the page is scrolled
// as a learner scrolls it, gates are dragged from the real palette with a
// pointer, MCX goes through the real chooser, and Check Result is tapped.
// The circuit is read back from the canvas, never set directly.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/level_completion_action.dart';
import 'package:quantumquiz/models/mastery_2_catalogue.dart';
import 'package:quantumquiz/models/mastery_challenge_catalogue.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/qq_levels.dart';
import 'package:quantumquiz/models/sandbox_circuit_persistence.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/level_ui_router.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/widgets/circuit_layout_metrics.dart';
import 'package:quantumquiz/widgets/composer_circuit_canvas.dart';
import 'package:quantumquiz/widgets/quantum_circuit_painter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The reported reproduction (Android 16 phone, 914×411 dp).
const _phoneLandscape = Size(914, 411);
const _phonePortrait = Size(411, 914);

/// A smaller landscape phone (360 dp tall) with side navigation.
const _smallLandscape = Size(732, 360);
const _tabletLandscape = Size(1280, 800);
const _tabletPortrait = Size(800, 1280);

const _compactLayout = ValueKey('compact-height-composer-layout');
const _compactPage = ValueKey('compact-height-composer-page-scroll');
const _pinnedPalette = ValueKey('compact-height-pinned-palette');

MasteryChallengeDefinition get _m45 => mastery2Catalogue.orderedDefinitions
    .singleWhere((d) => d.semanticId == 'every_control_matters');

ComposerLevel get _lesson71 => getJourneyLessonById(71)! as ComposerLevel;
ComposerLevel get _lesson1 => getJourneyLessonById(1)! as ComposerLevel;

enum _Activity { mastery45, lesson71, lesson1, sandbox5 }

/// Sets the view: logical [size] at 1×, with optional status-bar and
/// gesture-bar insets as on the emulator.
void _setView(WidgetTester tester, Size size,
    {double textScale = 1, bool systemBars = false}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = systemBars
      ? const FakeViewPadding(top: 24, bottom: 16)
      : FakeViewPadding.zero;
  tester.view.viewPadding = tester.view.padding;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
}

/// Pushes [activity] above a plain home route, as the app does, so a
/// completed activity can pop with its result. Returns the popped results.
Future<List<Object?>> _open(
  WidgetTester tester,
  _Activity activity, {
  required Size size,
  double textScale = 1,
  bool systemBars = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  debugQuantumComposerCircuitScale = null;
  _setView(tester, size, textScale: textScale, systemBars: systemBars);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final results = <Object?>[];
  Widget page() => switch (activity) {
        _Activity.mastery45 => LevelUIRouter.buildLevelUI(
            level: _m45.levelDefinition,
            levelId: _m45.displayOrder,
            masteryChallenge: _m45,
            onLevelUnlocked: (_) {},
          ),
        _Activity.lesson71 => QuantumComposer(
            activityDomain: NumericActivityDomain.journey,
            levelId: 71,
            level: _lesson71,
            onLevelUnlocked: (_) {},
          ),
        _Activity.lesson1 => QuantumComposer(
            activityDomain: NumericActivityDomain.journey,
            levelId: 1,
            level: _lesson1,
            onLevelUnlocked: (_) {},
          ),
        _Activity.sandbox5 => QuantumComposer(
            activityDomain: NumericActivityDomain.journey,
            levelId: -1,
            level: createSandboxComposerLevel(5),
            onLevelUnlocked: null,
          ),
      };
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              results.add(await Navigator.of(context).push<Object?>(
                  MaterialPageRoute<Object?>(builder: (_) => page())));
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  for (final dismiss in ['Got it', 'Start Composing']) {
    final button = find.text(dismiss);
    if (button.evaluate().isNotEmpty) {
      await tester.tap(button.first);
      await tester.pumpAndSettle();
    }
  }
  return results;
}

QuantumCircuit _circuit(WidgetTester tester) => tester
    .widget<ComposerCircuitCanvas>(find.byType(ComposerCircuitCanvas))
    .circuit;

bool _isCompact(WidgetTester tester) =>
    find.byKey(_compactLayout).evaluate().isNotEmpty;

Finder get _surface =>
    find.byKey(const ValueKey('circuit-interaction-surface'));

RenderBox _canvasBox(WidgetTester tester) => tester.renderObject<RenderBox>(find
    .descendant(of: _surface, matching: find.byType(GestureDetector))
    .first);

Offset _slotCentre(WidgetTester tester, int qubit, int column) =>
    _canvasBox(tester).localToGlobal(Offset(
      CircuitLayoutMetrics.padding +
          column * CircuitLayoutMetrics.gateSpacing +
          CircuitLayoutMetrics.gateSpacing / 2,
      CircuitLayoutMetrics.wireCenterY(qubit),
    ));

/// The part of the screen where the composer page shows content: the
/// compact page's viewport, or the whole view otherwise.
Rect _pageViewport(WidgetTester tester) {
  final page = find.byKey(_compactPage);
  if (page.evaluate().isEmpty) {
    return Offset.zero & tester.view.physicalSize;
  }
  return tester.getRect(page);
}

/// Scrolls the page the way a learner does — a finger swipe on the page —
/// until [qubit]'s wire is inside both the page viewport and the circuit
/// card.
Future<void> _scrollWireIntoView(WidgetTester tester, int qubit) async {
  for (var attempt = 0; attempt < 40; attempt++) {
    final viewport = _pageViewport(tester).deflate(4);
    final card = tester.getRect(_surface);
    final wire = _slotCentre(tester, qubit, 0);
    if (viewport.contains(wire) && card.contains(wire)) return;
    // Swipe by the distance still needed, at most most of a screen.
    final dy = (viewport.center.dy - wire.dy)
        .clamp(-viewport.height * .8, viewport.height * .8)
        .toDouble();
    // Swipe on the state panels' left margin, away from the canvas, so the
    // gesture is a page scroll and not a circuit edit.
    await tester.dragFrom(
        Offset(viewport.left + 2, viewport.center.dy), Offset(0, dy));
    await tester.pumpAndSettle();
  }
  fail('q$qubit could not be scrolled into view');
}

QuantumCircuitPainter? _previewPainter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<QuantumCircuitPainter>()
    .where((p) => p.previewGates != null || p.highlightedQubit != null)
    .firstOrNull;

/// A real pointer drag of [type] from its palette tile onto ([qubit],
/// [column]); returns the wire the canvas highlighted before release.
Future<int?> _dragGate(WidgetTester tester, SelectedGateType type, int qubit,
    {int column = 0}) async {
  await _scrollWireIntoView(tester, qubit);
  final tile = find.byKey(ValueKey('palette-gate-drag-${type.name}'));
  expect(tile, findsOneWidget);
  final start = tester.getCenter(tile);
  // The tile is visible where the drag starts (pinned palette on compact
  // height; never off screen).
  expect((Offset.zero & tester.view.physicalSize).contains(start), isTrue,
      reason: 'palette tile ${type.name} must be on screen');
  final to = _slotCentre(tester, qubit, column);
  final gesture = await tester.startGesture(start);
  await tester.pump(const Duration(milliseconds: 50));
  for (var i = 1; i <= 8; i++) {
    await gesture.moveTo(Offset.lerp(start, to, i / 8)!);
    await tester.pump(const Duration(milliseconds: 16));
  }
  final highlighted = _previewPainter(tester)?.highlightedQubit;
  await gesture.up();
  await tester.pumpAndSettle();
  return highlighted;
}

Future<void> _placeMcx(WidgetTester tester, int target,
    {required List<int> controls, int column = 0}) async {
  await _dragGate(tester, SelectedGateType.mcx, target, column: column);
  expect(find.byKey(const ValueKey('mcx-place')), findsOneWidget,
      reason: 'MCX chooser');
  // The chooser starts with every other qubit selected.
  for (var q = 0; q < 5; q++) {
    if (q == target || controls.contains(q)) continue;
    await tester.tap(find.byKey(ValueKey('mcx-control-q$q')));
    await tester.pump();
  }
  await tester.tap(find.byKey(const ValueKey('mcx-place')));
  await tester.pumpAndSettle();
}

Future<void> _check(WidgetTester tester) async {
  final button = find.text('Check Result').first;
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

List<SelectedGateType> _learnerTypes(QuantumCircuit c) => [
      for (final g in c.logicalGates)
        if (g.isDeletable) g.type,
    ];

/// The feedback's last character is on screen, inside the page viewport.
void _expectFeedbackFullyVisible(WidgetTester tester) {
  final feedback = find.byKey(const ValueKey('composer-check-feedback'));
  expect(feedback, findsOneWidget);
  final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: feedback, matching: find.byType(RichText)).first);
  expect(paragraph.didExceedMaxLines, isFalse);
  final text = paragraph.text.toPlainText();
  final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: text.length - 1, extentOffset: text.length));
  expect(boxes, isNotEmpty);
  final last = paragraph.localToGlobal(boxes.last.toRect().center);
  expect(_pageViewport(tester).contains(last), isTrue,
      reason: 'end of the Check feedback must be on screen');
}

void main() {
  group('layout selection', () {
    for (final (label, bars) in [('', false), (' with system bars', true)]) {
      testWidgets('Mastery 45 at 914×411$label uses compact height',
          (tester) async {
        await _open(tester, _Activity.mastery45,
            size: _phoneLandscape, systemBars: bars);
        expect(tester.takeException(), isNull);
        expect(_isCompact(tester), isTrue);
        expect(find.byKey(_pinnedPalette), findsOneWidget);
        // Natural drawing height: the canvas holds every wire and the whole
        // of a gate on q4 (the card border may take the last pixels of the
        // gate's soft shadow, as in portrait since M12B).
        final canvas = tester.getRect(find.byType(ComposerCircuitCanvas));
        expect(
            canvas.height,
            greaterThanOrEqualTo(CircuitLayoutMetrics.wireCenterY(4) +
                CircuitLayoutMetrics.gateSize / 2 +
                CircuitLayoutMetrics.gateShadowYOffset));
        // One vertical page scroll: the task panel is not a second one.
        expect(find.byKey(const ValueKey('mastery-composer-task-scroll')),
            findsNothing);
      });

      testWidgets('Lesson 71 at 914×411$label uses compact height',
          (tester) async {
        await _open(tester, _Activity.lesson71,
            size: _phoneLandscape, systemBars: bars);
        expect(tester.takeException(), isNull);
        expect(_isCompact(tester), isTrue);
      });
    }

    testWidgets('Lesson 1 keeps the two-column landscape layout',
        (tester) async {
      await _open(tester, _Activity.lesson1,
          size: _phoneLandscape, systemBars: true);
      expect(_isCompact(tester), isFalse);
      expect(find.byKey(const ValueKey('portrait-composer-page-scroll')),
          findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Lesson 1 on a 732×360 phone uses compact height',
        (tester) async {
      // The result column would be too narrow for its panels (it
      // overflowed before M12D.1).
      await _open(tester, _Activity.lesson1,
          size: _smallLandscape, systemBars: true);
      expect(_isCompact(tester), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Lesson 1 at 914×411 with 1.3× text uses compact height',
        (tester) async {
      await _open(tester, _Activity.lesson1,
          size: _phoneLandscape, textScale: 1.3, systemBars: true);
      expect(_isCompact(tester), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('5-qubit Sandbox keeps the two-column landscape layout',
        (tester) async {
      // No task panel: the circuit fits beside the result column.
      await _open(tester, _Activity.sandbox5, size: _phoneLandscape);
      expect(_isCompact(tester), isFalse);
      final canvas = tester.getRect(find.byType(ComposerCircuitCanvas));
      expect(_slotCentre(tester, 4, 0).dy, lessThan(canvas.bottom));
    });

    for (final (label, size) in [
      ('phone portrait', _phonePortrait),
      ('tablet landscape', _tabletLandscape),
      ('tablet portrait', _tabletPortrait),
    ]) {
      testWidgets('Mastery 45 $label is unchanged (not compact)',
          (tester) async {
        await _open(tester, _Activity.mastery45, size: size);
        expect(_isCompact(tester), isFalse);
        expect(tester.takeException(), isNull);
        if (size == _phonePortrait) {
          expect(find.byKey(const ValueKey('portrait-composer-page-scroll')),
              findsOneWidget);
        }
      });
    }
  });

  group('every wire reachable and droppable', () {
    for (final (label, size, scale) in [
      ('914×411', _phoneLandscape, 1.0),
      ('732×360', _smallLandscape, 1.0),
      ('914×411 at 1.3× text', _phoneLandscape, 1.3),
    ]) {
      testWidgets('Mastery 45 $label: X lands on q4 after scrolling',
          (tester) async {
        await _open(tester, _Activity.mastery45,
            size: size, textScale: scale, systemBars: true);
        expect(_isCompact(tester), isTrue);
        final highlighted = await _dragGate(tester, SelectedGateType.x, 4);
        final placed =
            _circuit(tester).logicalGates.where((g) => g.isDeletable);
        expect(highlighted, 4, reason: 'preview');
        expect(placed.single.anchor.qubit, 4, reason: 'committed');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a horizontally scrolled circuit takes a drop on q4',
        (tester) async {
      await _open(tester, _Activity.mastery45,
          size: _smallLandscape, systemBars: true);
      ScrollableState horizontal() => find
          .descendant(of: _surface, matching: find.byType(Scrollable))
          .evaluate()
          .map((e) => (e as StatefulElement).state as ScrollableState)
          .firstWhere((s) => s.position.axis == Axis.horizontal);
      // Fill q0 until the circuit is wider than its card.
      var column = 0;
      while (horizontal().position.maxScrollExtent <= 0 && column < 40) {
        await _dragGate(tester, SelectedGateType.x, 0, column: column++);
      }
      final depth = _circuit(tester).logicalGates.length;
      // Scroll the circuit's own horizontal view to its end.
      horizontal().position.jumpTo(horizontal().position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(horizontal().position.pixels, greaterThan(0));
      final before = _circuit(tester).logicalGates.length;
      final highlighted =
          await _dragGate(tester, SelectedGateType.x, 4, column: depth);
      expect(highlighted, 4);
      final added = _circuit(tester)
          .logicalGates
          .where((g) => g.anchor.qubit == 4 && g.isDeletable);
      expect(_circuit(tester).logicalGates.length, before + 1);
      // Native placement packs a gate to the leftmost free slot of its
      // wire; what matters is that it is committed to q4.
      expect(added, hasLength(1));
    });
  });

  group('Scenario A — Mastery 45 on a landscape phone', () {
    testWidgets('the displayed-input-only answer is rejected in full',
        (tester) async {
      await _open(tester, _Activity.mastery45,
          size: _phoneLandscape, systemBars: true);
      await _dragGate(tester, SelectedGateType.x, 3);
      await _check(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('Not yet'), findsWidgets);
      _expectFeedbackFullyVisible(tester);
      expect(find.textContaining('not only the one shown'), findsOneWidget);
    });

    testWidgets('the canonical circuit is accepted only after Check',
        (tester) async {
      final results = await _open(tester, _Activity.mastery45,
          size: _phoneLandscape, systemBars: true);
      await _dragGate(tester, SelectedGateType.x, 4, column: 0);
      await _placeMcx(tester, 3, controls: [0, 2, 4], column: 1);
      await _dragGate(tester, SelectedGateType.x, 4, column: 2);
      final c = _circuit(tester);
      final mcx =
          c.logicalGates.singleWhere((g) => g.type == SelectedGateType.mcx);
      expect(mcx.targetQubit, 3);
      expect([...mcx.controlQubits]..sort(), [0, 2, 4]);
      final byColumn = [...c.logicalGates]
        ..sort((a, b) => a.column.compareTo(b.column));
      expect([
        for (final g in byColumn) g.type
      ], [
        SelectedGateType.x,
        SelectedGateType.mcx,
        SelectedGateType.x,
      ]);
      expect(byColumn.first.anchor.qubit, 4);
      expect(byColumn.last.anchor.qubit, 4);
      // Not validated automatically.
      expect(find.textContaining('Challenge Complete'), findsNothing);
      await _check(tester);
      expect(find.textContaining('Challenge Complete'), findsWidgets);
      await tester.pumpAndSettle();
      expect(results, isEmpty, reason: 'completion dialog still open');
    });
  });

  group('Scenario B — Lesson 71 on a landscape phone', () {
    testWidgets('the phase oracle is built by drags and accepted',
        (tester) async {
      final results = await _open(tester, _Activity.lesson71,
          size: _phoneLandscape, systemBars: true);
      final fixed = _circuit(tester).logicalGates.length;
      expect(fixed, greaterThan(0), reason: 'authored fixed prefix');
      final firstFree = _circuit(tester)
              .logicalGates
              .map((g) => g.column)
              .fold(-1, (int a, int b) => a > b ? a : b) +
          1;
      await _dragGate(tester, SelectedGateType.x, 0, column: firstFree);
      await _dragGate(tester, SelectedGateType.x, 2, column: firstFree);
      await _placeMcx(tester, 4, controls: [0, 1, 2, 3], column: firstFree + 1);
      await _dragGate(tester, SelectedGateType.x, 0, column: firstFree + 2);
      await _dragGate(tester, SelectedGateType.x, 2, column: firstFree + 2);
      final mcx = _circuit(tester)
          .logicalGates
          .singleWhere((g) => g.type == SelectedGateType.mcx);
      expect(mcx.targetQubit, 4);
      expect([...mcx.controlQubits]..sort(), [0, 1, 2, 3]);
      expect(_lesson71.evaluateCircuit(_circuit(tester)).success, isTrue);
      expect(results, isEmpty, reason: 'no automatic validation');
      await _check(tester);
      await tester.pumpAndSettle();
      expect(results, [LevelCompletionAction.nextLevel]);
    });
  });

  group('Scenario C — orientation changes keep the activity', () {
    testWidgets('portrait → landscape → portrait with a partial circuit',
        (tester) async {
      await _open(tester, _Activity.lesson71,
          size: _phonePortrait, systemBars: true);
      final circuit = _circuit(tester);
      final firstFree = circuit.logicalGates
              .map((g) => g.column)
              .fold(-1, (int a, int b) => a > b ? a : b) +
          1;
      await _dragGate(tester, SelectedGateType.x, 0, column: firstFree);
      List<Object> snapshot() => [
            for (final g in _circuit(tester).logicalGates)
              (g.id, g.type, g.anchor, g.targetQubit, g.controlQubits.join(','))
          ];
      final portrait = snapshot();

      _setView(tester, _phoneLandscape, systemBars: true);
      await tester.pumpAndSettle();
      expect(_isCompact(tester), isTrue);
      expect(identical(_circuit(tester), circuit), isTrue,
          reason: 'the circuit is not reinitialised');
      expect(snapshot(), portrait);
      expect(
          find.byKey(const ValueKey('composer-check-feedback')), findsNothing,
          reason: 'rotation does not validate');
      await _dragGate(tester, SelectedGateType.x, 2, column: firstFree);
      await _placeMcx(tester, 4, controls: [0, 1, 2, 3], column: firstFree + 1);
      final landscape = snapshot();

      _setView(tester, _phonePortrait, systemBars: true);
      await tester.pumpAndSettle();
      expect(_isCompact(tester), isFalse);
      expect(snapshot(), landscape);
      await _dragGate(tester, SelectedGateType.x, 0, column: firstFree + 2);

      _setView(tester, _phoneLandscape, systemBars: true);
      await tester.pumpAndSettle();
      await _dragGate(tester, SelectedGateType.x, 2, column: firstFree + 2);
      expect(_lesson71.evaluateCircuit(_circuit(tester)).success, isTrue);
      expect(_learnerTypes(_circuit(tester)), hasLength(5));
    });
  });

  group('no layout exceptions', () {
    for (final activity in _Activity.values) {
      for (final (size, scale) in [
        (_phoneLandscape, 1.0),
        (_phoneLandscape, 1.3),
        (_smallLandscape, 1.0),
        (_smallLandscape, 1.3),
        (const Size(640, 360), 1.3),
        (_phonePortrait, 1.3),
      ]) {
        testWidgets('${activity.name} at $size ×$scale', (tester) async {
          await _open(tester, activity,
              size: size, textScale: scale, systemBars: true);
          expect(tester.takeException(), isNull);
          // The last wire is reachable on screen.
          await _scrollWireIntoView(
              tester, _circuit(tester).currentLevel.numQubits - 1);
        });
      }
    }
  });

  // v2.6 M12F (M12E-O01): Check is reachable beside the pinned palette in
  // the compact-height layout, runs the same action, and its feedback is
  // shown from the top without a long scroll.
  group('M12F — compact Check beside the pinned palette', () {
    const compactCheck = ValueKey('compact-height-check-action');

    Rect screen(WidgetTester tester) => Offset.zero & tester.view.physicalSize;

    Future<void> checkCompact(WidgetTester tester) async {
      final button = find.byKey(compactCheck);
      expect(screen(tester).contains(tester.getCenter(button)), isTrue,
          reason: 'compact Check must be on screen without scrolling');
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    /// The feedback's first and last characters are inside the viewport.
    void expectFeedbackReadable(WidgetTester tester) {
      final feedback = find.byKey(const ValueKey('composer-check-feedback'));
      expect(feedback, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: feedback, matching: find.byType(RichText)).first);
      final text = paragraph.text.toPlainText();
      Offset at(int i) => paragraph.localToGlobal(paragraph
          .getBoxesForSelection(
              TextSelection(baseOffset: i, extentOffset: i + 1))
          .first
          .toRect()
          .center);
      final viewport = _pageViewport(tester);
      expect(viewport.contains(at(0)), isTrue,
          reason: 'feedback must start on screen');
      expect(viewport.contains(at(text.length - 1)), isTrue,
          reason: 'end of the feedback must be on screen');
    }

    List<Object> snapshot(WidgetTester tester) => [
          for (final g in _circuit(tester).logicalGates)
            (g.id, g.type, g.anchor, g.targetQubit, g.controlQubits.join(','))
        ];

    for (final (size, scale) in [
      (_phoneLandscape, 1.0),
      (_phoneLandscape, 1.3),
      (_smallLandscape, 1.0),
      (_smallLandscape, 1.3),
    ]) {
      for (final activity in [_Activity.lesson71, _Activity.mastery45]) {
        testWidgets(
            '${activity.name} at $size ×$scale: Check is beside the '
            'palette and shares the Check Result action', (tester) async {
          await _open(tester, activity,
              size: size, textScale: scale, systemBars: true);
          expect(tester.takeException(), isNull);
          expect(_isCompact(tester), isTrue);
          final button = find.byKey(compactCheck);
          expect(button, findsOneWidget);
          // Same row as the pinned palette, on screen at the top of the page.
          final palette = tester.getRect(find.byKey(_pinnedPalette));
          final check = tester.getRect(button);
          expect(
              check.center.dy, closeTo(palette.center.dy, palette.height / 2));
          expect(check.left, greaterThanOrEqualTo(palette.right));
          expect(
              screen(tester).contains(check.bottomRight - const Offset(1, 1)),
              isTrue);
          // Small: it does not crowd the palette out.
          expect(check.width, lessThan(palette.width / 3));
          // The full Check Result button is still on the page.
          expect(find.text('Check Result'), findsOneWidget);
          // Same action and enabled state as Check Result.
          final compactOnPressed =
              tester.widget<ButtonStyleButton>(button).onPressed;
          expect(compactOnPressed, isNotNull);
          final full = tester
              .widgetList(find.ancestor(
                  of: find.text('Check Result'),
                  matching: find.byWidgetPredicate((w) =>
                      w is ButtonStyleButton ||
                      w.runtimeType.toString() == 'QubitQuestActionButton')))
              .first;
          final fullOnPressed = full is ButtonStyleButton
              ? full.onPressed
              : (full as dynamic).onPressed as VoidCallback?;
          expect(compactOnPressed, fullOnPressed);
        });
      }
    }

    for (final scale in [1.0, 1.3]) {
      testWidgets(
          'Lesson 71 ×$scale: reject, keep editing, accept — all from the '
          'compact Check', (tester) async {
        final results = await _open(tester, _Activity.lesson71,
            size: _phoneLandscape, textScale: scale, systemBars: true);
        final firstFree = _circuit(tester)
                .logicalGates
                .map((g) => g.column)
                .fold(-1, (int a, int b) => a > b ? a : b) +
            1;
        // An incomplete oracle: the MCX without the X conjugation.
        await _placeMcx(tester, 4,
            controls: [0, 1, 2, 3], column: firstFree + 1);
        final before = snapshot(tester);
        expect(
            find.byKey(const ValueKey('composer-check-feedback')), findsNothing,
            reason: 'no automatic validation');
        await checkCompact(tester);
        expect(find.textContaining('Not yet'), findsWidgets);
        expectFeedbackReadable(tester);
        expect(snapshot(tester), before, reason: 'checking keeps the circuit');
        expect(results, isEmpty);
        // Back to editing: wires scroll into view, the palette stays pinned.
        await _dragGate(tester, SelectedGateType.x, 0, column: firstFree);
        await _dragGate(tester, SelectedGateType.x, 2, column: firstFree);
        await _dragGate(tester, SelectedGateType.x, 0, column: firstFree + 2);
        await _dragGate(tester, SelectedGateType.x, 2, column: firstFree + 2);
        expect(_lesson71.evaluateCircuit(_circuit(tester)).success, isTrue);
        expect(results, isEmpty, reason: 'still no automatic validation');
        await checkCompact(tester);
        expect(results, [LevelCompletionAction.nextLevel]);
      });
    }

    testWidgets('Mastery 45 ×1.3: the rejection is readable in full',
        (tester) async {
      final results = await _open(tester, _Activity.mastery45,
          size: _phoneLandscape, textScale: 1.3, systemBars: true);
      await _dragGate(tester, SelectedGateType.x, 3);
      await checkCompact(tester);
      expect(find.textContaining('Not yet'), findsWidgets);
      expectFeedbackReadable(tester);
      expect(find.textContaining('not only the one shown'), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('Mastery 45: the canonical circuit is accepted from Check',
        (tester) async {
      await _open(tester, _Activity.mastery45,
          size: _phoneLandscape, systemBars: true);
      await _dragGate(tester, SelectedGateType.x, 4, column: 0);
      await _placeMcx(tester, 3, controls: [0, 2, 4], column: 1);
      await _dragGate(tester, SelectedGateType.x, 4, column: 2);
      expect(find.textContaining('Challenge Complete'), findsNothing);
      await checkCompact(tester);
      expect(find.textContaining('Challenge Complete'), findsWidgets);
    });

    for (final (name, activity, size) in [
      ('Lesson 1 two-column landscape', _Activity.lesson1, _phoneLandscape),
      ('Lesson 71 portrait', _Activity.lesson71, _phonePortrait),
      ('Lesson 71 tablet landscape', _Activity.lesson71, _tabletLandscape),
      ('Lesson 71 tablet portrait', _Activity.lesson71, _tabletPortrait),
      ('Mastery 45 tablet landscape', _Activity.mastery45, _tabletLandscape),
      ('5-qubit Sandbox landscape', _Activity.sandbox5, _phoneLandscape),
    ]) {
      testWidgets('$name has no compact Check', (tester) async {
        await _open(tester, activity, size: size, systemBars: true);
        expect(find.byKey(compactCheck), findsNothing);
      });
    }
  });
}

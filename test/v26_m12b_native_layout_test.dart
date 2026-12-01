// v2.6 M12B (M12A-D07): native tablet layouts give the circuit room,
// size result panels to their content and keep Check Result on screen;
// phone layouts keep their geometry.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/mastery_2_catalogue.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/sandbox_circuit_persistence.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/widgets/circuit_layout_metrics.dart';
import 'package:quantumquiz/widgets/composer_circuit_canvas.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tabletLandscape = Size(1280, 800);
const _tabletPortrait = Size(800, 1280);
const _phonePortrait = Size(411, 914);
const _phoneLandscape = Size(914, 411);
const _wide = Size(1920, 1080);

ComposerLevel _lesson(int qubits) => ComposerLevel(
      taskDescription: 'Layout fixture',
      numQubits: qubits,
      initialQubitsStateStr: '0' * qubits,
      initialQubitsState: ComposerLevel.getZeroStateVector(qubits),
      availableGates: [
        Gate.fromIdentifier(SelectedGateType.hadamard),
        Gate.fromIdentifier(SelectedGateType.x),
      ],
      solutionFinalVector: [
        for (final a in ComposerLevel.getOneStateVector(qubits)) [a]
      ],
    );

Future<QuantumCircuit> _pump(WidgetTester tester, Size size,
    {int qubits = 1, bool sandbox = false}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  QuantumCircuit? model;
  final base = sandbox ? createSandboxComposerLevel(qubits) : _lesson(qubits);
  final level = ComposerLevel(
    taskDescription: base.taskDescription,
    numQubits: qubits,
    initialQubitsStateStr: base.initialQubitsStateStr,
    initialQubitsState: base.initialQubitsState,
    availableGates: base.availableGates,
    solutionFinalVector: base.solutionFinalVector,
    preInsertedGates: (c) {
      model ??= c;
      for (var q = 0; q < qubits; q++) {
        c.insertSinglePlacedGateAt(
            Gate.fromIdentifier(SelectedGateType.hadamard), 0, q);
      }
    },
  );
  await tester.pumpWidget(MaterialApp(
    home: QuantumComposer(
      activityDomain: NumericActivityDomain.journey,
      levelId: sandbox ? -1 : 9002,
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
  return model!;
}

double _scale(WidgetTester tester) =>
    tester.widget<ComposerCircuitCanvas>(find.byType(ComposerCircuitCanvas))
        .scale;

void main() {
  for (final (label, size, expected) in const [
    ('phone portrait', _phonePortrait, 1.0),
    ('phone landscape', _phoneLandscape, 1.0),
    ('tablet landscape', _tabletLandscape, 1.5),
    ('tablet portrait', _tabletPortrait, 1.5),
  ]) {
    testWidgets('$label circuit scale is $expected', (tester) async {
      await _pump(tester, size);
      expect(_scale(tester), expected);
    });
  }

  for (final size in [
    _phonePortrait,
    _phoneLandscape,
    _tabletLandscape,
    _tabletPortrait,
    _wide
  ]) {
    for (final qubits in [1, 2, 3, 5]) {
      testWidgets('$qubits qubits at $size lay out without overflow',
          (tester) async {
        await _pump(tester, size, qubits: qubits);
        expect(tester.takeException(), isNull);
        // Every wire is inside the circuit card.
        final canvas = tester.getRect(find.byType(ComposerCircuitCanvas));
        final box = tester.renderObject<RenderBox>(find
            .descendant(
                of: find.byKey(const ValueKey('circuit-interaction-surface')),
                matching: find.byType(GestureDetector))
            .first);
        final lastWire = box.localToGlobal(
            Offset(0, CircuitLayoutMetrics.wireCenterY(qubits - 1)));
        expect(lastWire.dy, lessThan(canvas.bottom), reason: 'q${qubits - 1}');
        // Check Result is on screen without scrolling on tablets.
        if (size.shortestSide >= 720) {
          final check = tester.getRect(find.text('Check Result').first);
          expect(check.bottom, lessThanOrEqualTo(size.height));
        }
      });
    }
  }

  testWidgets('Mastery 45 shows all five wires on a landscape tablet',
      (tester) async {
    // On-device M12B finding: the tall Mastery task panel leaves less
    // height for the circuit; the tablet scale must fit that budget.
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = _tabletLandscape;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final definition = mastery2Catalogue.orderedDefinitions
        .singleWhere((d) => d.semanticId == 'every_control_matters');
    await tester.pumpWidget(MaterialApp(
      home: QuantumComposer(
        activityDomain: NumericActivityDomain.historicalMastery,
        levelId: ProgressionRules.legacyMasteryFirstId + 44,
        level: definition.levelDefinition as ComposerLevel,
        masteryChallenge: definition,
        onLevelUnlocked: null,
      ),
    ));
    await tester.pumpAndSettle();
    if (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
    expect(_scale(tester), greaterThanOrEqualTo(1.0));
    final canvas = tester.getRect(find.byType(ComposerCircuitCanvas));
    final box = tester.renderObject<RenderBox>(find
        .descendant(
            of: find.byKey(const ValueKey('circuit-interaction-surface')),
            matching: find.byType(GestureDetector))
        .first);
    final q4 = box.localToGlobal(Offset(0, CircuitLayoutMetrics.wireCenterY(4)));
    expect(q4.dy, lessThan(canvas.bottom - 4), reason: 'q4 must be visible');
  });

  testWidgets('tablet landscape result panels are sized to their content',
      (tester) async {
    await _pump(tester, _tabletLandscape);
    final current = tester.getRect(
        find.byKey(const ValueKey('composer-current-state-panel')));
    final target = tester
        .getRect(find.byKey(const ValueKey('composer-target-state-panel')));
    // Two rows each: far less than half of the 800 dp screen (M12A: each
    // panel stretched to ~300 dp).
    expect(current.height, lessThan(160));
    expect(target.height, lessThan(160));
    // Check Result follows the panels rather than the screen bottom.
    final check = tester.getRect(find.text('Check Result').first);
    expect(check.top - target.bottom, lessThan(60));
  });

  testWidgets('tablet landscape dense 5-qubit states scroll inside the panel',
      (tester) async {
    await _pump(tester, _tabletLandscape, qubits: 5);
    expect(tester.takeException(), isNull);
    final current = tester.getRect(
        find.byKey(const ValueKey('composer-current-state-panel')));
    expect(current.bottom, lessThan(_tabletLandscape.height));
  });

  testWidgets('dense states wrap by whole terms on tablets (D13)',
      (tester) async {
    await _pump(tester, _tabletPortrait, qubits: 5);
    expect(find.byKey(const ValueKey('state-expression-wrapped')),
        findsWidgets);
    expect(find.byKey(const ValueKey('state-expression-copy')), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phones keep the scrollable single-line expression',
      (tester) async {
    await _pump(tester, _phonePortrait, qubits: 5);
    expect(find.byKey(const ValueKey('state-expression-wrapped')),
        findsNothing);
    expect(find.byKey(const ValueKey('state-expression-horizontal-scroll')),
        findsWidgets);
  });

  testWidgets('tablet portrait stacks the activity, states side by side',
      (tester) async {
    await _pump(tester, _tabletPortrait, qubits: 2);
    final section = find.byKey(const ValueKey('portrait-state-section'));
    expect(tester.widget(section), isA<Row>());
    final circuit = tester.getRect(find.byType(ComposerCircuitCanvas));
    // Full width circuit (M12A: 68% column).
    expect(circuit.width, greaterThan(_tabletPortrait.width * .85));
  });

  testWidgets('very wide displays cap the content width', (tester) async {
    await _pump(tester, _wide);
    final capped =
        tester.getRect(find.byKey(const ValueKey('composer-content-width-cap')));
    expect(capped.width, lessThanOrEqualTo(1200));
  });

  testWidgets('a placed gate moves to the wire under the pointer at 1.5×',
      (tester) async {
    final model = await _pump(tester, _tabletLandscape, qubits: 5, sandbox: true);
    expect(_scale(tester), 1.5);
    final box = tester.renderObject<RenderBox>(find
        .descendant(
            of: find.byKey(const ValueKey('circuit-interaction-surface')),
            matching: find.byType(GestureDetector))
        .first);
    Offset slot(int q, int c) => box.localToGlobal(Offset(
        CircuitLayoutMetrics.padding +
            c * CircuitLayoutMetrics.gateSpacing +
            CircuitLayoutMetrics.gateSpacing / 2,
        CircuitLayoutMetrics.wireCenterY(q)));
    // Add an X on q0 column 1, then move it to q3 column 1.
    model.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.x), 1, 0);
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(slot(0, 1));
    for (var i = 1; i <= 6; i++) {
      await gesture.moveTo(Offset.lerp(slot(0, 1), slot(3, 1), i / 6)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    final x =
        model.logicalGates.singleWhere((g) => g.type == SelectedGateType.x);
    expect(x.anchor.qubit, 3);
  });
}

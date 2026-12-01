// v2.6 M12B (M12A-D02): a gate dragged from the native palette lands in
// the slot under the pointer, and the drop preview shows that same slot.
//
// Every gesture here is a real pointer drag from the centre of a palette
// tile (TestGesture down/move/up); no slot-placement callback is invoked
// directly. Before the fix the palette used Flutter's default child anchor,
// so the canvas resolved the tile's top-left corner instead of the pointer.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/widgets/circuit_layout_metrics.dart';
import 'package:quantumquiz/widgets/composer_circuit_canvas.dart';
import 'package:quantumquiz/widgets/quantum_circuit_painter.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tabletLandscape = Size(1280, 800);
const _tabletPortrait = Size(800, 1280);
const _phonePortrait = Size(411, 914);
const _phoneLandscape = Size(914, 411);

Future<QuantumCircuit> _pumpComposer(
  WidgetTester tester, {
  required int qubits,
  required Size size,
  List<SelectedGateType> palette = const [
    SelectedGateType.hadamard,
    SelectedGateType.x,
    SelectedGateType.cnot,
    SelectedGateType.mcx,
  ],
  void Function(QuantumCircuit circuit)? preInsert,
}) async {
  SharedPreferences.setMockInitialValues({});
  QuantumCircuit? model;
  final level = ComposerLevel(
    taskDescription: 'Palette drop test',
    numQubits: qubits,
    initialQubitsStateStr: '0' * qubits,
    initialQubitsState: ComposerLevel.getZeroStateVector(qubits),
    availableGates: [for (final t in palette) Gate.fromIdentifier(t)],
    solutionFinalVector: const [],
    preInsertedGates: (circuit) {
      model ??= circuit;
      preInsert?.call(circuit);
    },
  );
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    home: QuantumComposer(
      activityDomain: NumericActivityDomain.journey,
      key: UniqueKey(),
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
  return model!;
}

Finder _paletteTile(SelectedGateType type) =>
    find.byKey(ValueKey('palette-gate-drag-${type.name}'));

/// Global position of the centre of slot (qubit, column), read from the
/// canvas's own transform so any display scale is respected.
Offset _slotCentre(WidgetTester tester, int qubit, int column) {
  final surface = find.byKey(const ValueKey('circuit-interaction-surface'));
  final box = tester.renderObject<RenderBox>(find.descendant(
      of: surface, matching: find.byType(GestureDetector)).first);
  return box.localToGlobal(Offset(
    CircuitLayoutMetrics.padding +
        column * CircuitLayoutMetrics.gateSpacing +
        CircuitLayoutMetrics.gateSpacing / 2,
    CircuitLayoutMetrics.wireCenterY(qubit),
  ));
}

QuantumCircuitPainter? _previewPainter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<QuantumCircuitPainter>()
    .where((p) => p.previewGates != null || p.highlightedQubit != null)
    .firstOrNull;

/// Drags [type] from the centre of its palette tile to [to] and releases.
/// Returns the qubit the canvas highlighted just before release.
Future<int?> _dragFromPalette(
    WidgetTester tester, SelectedGateType type, Offset to) async {
  await tester.ensureVisible(_paletteTile(type));
  await tester.pumpAndSettle();
  final gesture = await tester.startGesture(tester.getCenter(_paletteTile(type)));
  await tester.pump(const Duration(milliseconds: 50));
  // Approach in steps, like a finger, and settle on the destination.
  final start = tester.getCenter(_paletteTile(type));
  for (var i = 1; i <= 6; i++) {
    await gesture.moveTo(Offset.lerp(start, to, i / 6)!);
    await tester.pump(const Duration(milliseconds: 16));
  }
  final highlighted = _previewPainter(tester)?.highlightedQubit;
  await gesture.up();
  await tester.pumpAndSettle();
  return highlighted;
}

void main() {
  for (final (label, size) in const [
    ('tablet landscape', _tabletLandscape),
    ('tablet portrait', _tabletPortrait),
    ('phone portrait', _phonePortrait),
    ('phone landscape', _phoneLandscape),
  ]) {
    group(label, () {
      for (final qubit in [0, 2, 4]) {
        testWidgets('H lands on q$qubit, the wire under the pointer',
            (tester) async {
          final model = await _pumpComposer(tester, qubits: 5, size: size);
          final previewed = await _dragFromPalette(tester,
              SelectedGateType.hadamard, _slotCentre(tester, qubit, 0));
          expect(previewed, qubit, reason: 'preview');
          expect(model.logicalGates, hasLength(1));
          expect(model.logicalGates.single.type, SelectedGateType.hadamard);
          expect(model.logicalGates.single.anchor.qubit, qubit,
              reason: 'committed');
        });
      }

      testWidgets('a drop a quarter-pitch off a wire still takes that wire',
          (tester) async {
        final model = await _pumpComposer(tester, qubits: 5, size: size);
        final pitch =
            _slotCentre(tester, 1, 0).dy - _slotCentre(tester, 0, 0).dy;
        await _dragFromPalette(tester, SelectedGateType.x,
            _slotCentre(tester, 3, 0) + Offset(0, pitch * .24));
        await _dragFromPalette(tester, SelectedGateType.x,
            _slotCentre(tester, 1, 0) - Offset(0, pitch * .24));
        expect(model.logicalGates.map((g) => g.anchor.qubit).toSet(), {3, 1});
      });

      testWidgets('later columns follow the pointer horizontally',
          (tester) async {
        final model = await _pumpComposer(tester, qubits: 3, size: size,
            preInsert: (c) {
          for (var col = 0; col < 3; col++) {
            c.insertSinglePlacedGateAt(
                Gate.fromIdentifier(SelectedGateType.x), col, 0);
          }
        });
        // q0 holds X X X; a drop on column 2 inserts before the third X.
        // (An empty wire would compact the gate to column 0.)
        await _dragFromPalette(
            tester, SelectedGateType.hadamard, _slotCentre(tester, 0, 2));
        final h = model.logicalGates
            .singleWhere((g) => g.type == SelectedGateType.hadamard);
        expect(h.anchor.qubit, 0);
        expect(h.anchor.column, 2);
      });

      testWidgets('two-qubit CX: the dropped wire is the target',
          (tester) async {
        final model = await _pumpComposer(tester, qubits: 2, size: size);
        await _dragFromPalette(
            tester, SelectedGateType.cnot, _slotCentre(tester, 1, 0));
        final cx = model.logicalGates.single;
        expect(cx.type, SelectedGateType.cnot);
        expect(cx.targetQubit, 1);
        expect(cx.controlQubits, [0]);
      });

      testWidgets('MCX: the dialog proposes the dropped wire as target',
          (tester) async {
        final model = await _pumpComposer(tester, qubits: 5, size: size);
        await _dragFromPalette(
            tester, SelectedGateType.mcx, _slotCentre(tester, 4, 0));
        expect(find.textContaining('Target: q4'), findsWidgets);
        // Cancelling the dialog leaves the circuit unchanged.
        await tester.tap(find.text('Cancel').last);
        await tester.pumpAndSettle();
        expect(model.isCircuitEmpty(), isTrue);
      });

      testWidgets('cancelled and off-canvas drags change nothing',
          (tester) async {
        final model = await _pumpComposer(tester, qubits: 5, size: size);
        final tile = tester.getCenter(_paletteTile(SelectedGateType.x));
        var gesture = await tester.startGesture(tile);
        await gesture.moveTo(_slotCentre(tester, 2, 0));
        await tester.pump();
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(model.isCircuitEmpty(), isTrue);

        gesture = await tester.startGesture(tile);
        await gesture.moveTo(const Offset(2, 2));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
        expect(model.isCircuitEmpty(), isTrue);
      });
    });
  }

  testWidgets('a scrolled long circuit resolves the visible column',
      (tester) async {
    final model = await _pumpComposer(tester, qubits: 2, size: _phonePortrait,
        preInsert: (c) {
      for (var col = 0; col < 14; col++) {
        c.insertSinglePlacedGateAt(
            Gate.fromIdentifier(SelectedGateType.x), col, 0);
      }
    });
    final canvas = find.byType(ComposerCircuitCanvas);
    final scrollable = find
        .descendant(of: canvas, matching: find.byType(Scrollable))
        .first;
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.maxScrollExtent, greaterThan(0),
        reason: 'the circuit must be wider than the phone');
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final offset = position.pixels;
    // The interaction surface is the fixed viewport; content column 12 is
    // drawn [offset] pixels further left once scrolled.
    final target = _slotCentre(tester, 0, 12) - Offset(offset, 0);
    expect(tester.getRect(find.byType(ComposerCircuitCanvas)).contains(target),
        isTrue);
    await _dragFromPalette(tester, SelectedGateType.hadamard, target);
    final h = model.logicalGates
        .singleWhere((g) => g.type == SelectedGateType.hadamard);
    expect(h.anchor.qubit, 0);
    expect(h.anchor.column, 12, reason: 'scroll offset $offset');
  });
}

import 'dart:math' as math;

import 'package:advance_math/advance_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/circuit_execution_trace.dart';
import 'package:quantumquiz/models/circuit_executor.dart';
import 'package:quantumquiz/models/circuit_program.dart';
import 'package:quantumquiz/models/gate_id.dart';
import 'package:quantumquiz/models/quantum_matrix.dart';
import 'package:quantumquiz/models/bloch_explorer_model.dart';
import 'package:quantumquiz/models/sandbox_program_snapshot.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';

/// v2.7 M1: the execution-trace foundation. Every expected value is derived
/// by hand from the conventions in docs/v2.7/V27_SCIENTIFIC_CONVENTIONS.md
/// (q0 = top wire = least-significant bit) and cross-checked against the
/// existing matrix simulator.

const s = 0.7071067811865476; // 1/√2

int _nextId = 1;
CircuitProgram program(List<CircuitOperation> ops,
        {int n = 1, int c = 0, List<Complex>? initial}) =>
    CircuitProgram(
        qubitCount: n,
        classicalBitCount: c,
        initialState: initial ??
            List.generate(1 << n, (i) => Complex(i == 0 ? 1 : 0, 0)),
        operations: ops);

UnitaryOperation u(int column, SelectedGateType type,
        {int q = 0,
        int? control,
        int? second,
        List<int>? controls,
        double? angle}) =>
    UnitaryOperation(
        id: GateId(_nextId++),
        column: column,
        gate: Gate.fromIdentifier(type, angle: angle),
        target: q,
        control: control,
        secondControl: second,
        multiControls: controls);

MeasureZOperation meas(int column, {int q = 0, int c = 0}) => MeasureZOperation(
    id: GateId(_nextId++), column: column, qubit: q, classicalBit: c);

void expectState(ExecutionSnapshot snap, List<Complex> expected,
    {double tol = 1e-12}) {
  expect(snap.dimension, expected.length);
  for (var i = 0; i < expected.length; i++) {
    expect(snap.amplitude(i).real, closeTo(expected[i].real.toDouble(), tol),
        reason: 'Re amplitude $i at step ${snap.index}');
    expect(snap.amplitude(i).imaginary,
        closeTo(expected[i].imaginary.toDouble(), tol),
        reason: 'Im amplitude $i at step ${snap.index}');
  }
}

Complex c(num re, [num im = 0]) => Complex(re, im);

/// The existing matrix simulator's result for [p] (QuantumCircuit.runSimulation
/// via the persisted Sandbox restore path).
List<Complex> matrixSimulator(CircuitProgram p) {
  final label = List.filled(p.qubitCount, '0').join();
  final circuit = SandboxProgramSnapshot(p, initialStateLabel: label)
      .restoreCircuit()
    ..runSimulation();
  final result = circuit.currentState.stateVector.toList();
  circuit.dispose();
  return result;
}

/// Reusable phase oracle: −1 on |11⟩ of (a, b), identity elsewhere.
List<UnitaryOperation> phaseOracle11(int column, {int a = 0, int b = 1}) =>
    [u(column, SelectedGateType.cz, q: b, control: a)];

void main() {
  final executor = CircuitExecutor();

  group('single-qubit evolution', () {
    test('initial snapshot is the program input, before any operation', () {
      final t = executor.trace(program([u(0, SelectedGateType.x)]));
      expect(t.initial.isInitial, isTrue);
      expect(t.initial.index, 0);
      expectState(t.initial, [c(1), c(0)]);
      expect(t.snapshots, hasLength(2));
    });

    test('X, then repeated X, returns to |0⟩ through |1⟩', () {
      final t = executor.trace(program([
        u(0, SelectedGateType.x),
        u(1, SelectedGateType.x),
        u(2, SelectedGateType.x),
      ]));
      expectState(t.snapshots[1], [c(0), c(1)]);
      expectState(t.snapshots[2], [c(1), c(0)]);
      expectState(t.finalSnapshot, [c(0), c(1)]);
      expect(t.isDeterministic, isTrue);
      expect(t.trajectoryProbability, 1);
    });

    test('H·H = I with |+⟩ as the visible intermediate state', () {
      final t = executor.trace(program(
          [u(0, SelectedGateType.hadamard), u(1, SelectedGateType.hadamard)]));
      expectState(t.snapshots[1], [c(s), c(s)]);
      expect(t.snapshots[1].probabilities[0], closeTo(.5, 1e-12));
      expectState(t.finalSnapshot, [c(1), c(0)]);
    });
  });

  group('entanglement', () {
    test('Bell state: H(q0) then CX(q0→q1)', () {
      final t = executor.trace(program([
        u(0, SelectedGateType.hadamard),
        u(1, SelectedGateType.cnot, q: 1, control: 0),
      ], n: 2));
      // After H on q0: (|00⟩ + |01⟩)/√2 → indices 0 and 1.
      expectState(t.snapshots[1], [c(s), c(s), c(0), c(0)]);
      // After CX: (|00⟩ + |11⟩)/√2.
      expectState(t.finalSnapshot, [c(s), c(0), c(0), c(s)]);
      expect(t.finalSnapshot.probabilityOfOne(0), closeTo(.5, 1e-12));
      expect(t.finalSnapshot.probabilityOfOne(1), closeTo(.5, 1e-12));
    });

    test('GHZ: H(q0), CX(q0→q1), CX(q1→q2)', () {
      final t = executor.trace(program([
        u(0, SelectedGateType.hadamard),
        u(1, SelectedGateType.cnot, q: 1, control: 0),
        u(2, SelectedGateType.cnot, q: 2, control: 1),
      ], n: 3));
      final ghz = List.generate(8, (i) => c(i == 0 || i == 7 ? s : 0));
      expectState(t.finalSnapshot, ghz);
      expect(t.columnSteps.map((x) => x.column), [0, 1, 2]);
    });
  });

  group('phase and rotations', () {
    test('relative phase: H, S gives (|0⟩ + i|1⟩)/√2; Z gives a relative π',
        () {
      final t = executor.trace(program([
        u(0, SelectedGateType.hadamard),
        u(1, SelectedGateType.s),
        u(2, SelectedGateType.s),
      ]));
      expectState(t.snapshots[2], [c(s), c(0, s)]);
      expect(t.snapshots[2].relativePhase(0, 1), closeTo(math.pi / 2, 1e-12));
      // S·S = Z: |−⟩, relative phase π, same probabilities as |+⟩.
      expectState(t.finalSnapshot, [c(s), c(-s)]);
      expect(t.finalSnapshot.relativePhase(0, 1)!.abs(),
          closeTo(math.pi, 1e-12));
      expect(t.finalSnapshot.probabilities,
          [closeTo(.5, 1e-12), closeTo(.5, 1e-12)]);
    });

    test('global phase is kept, never canonicalised: Z|1⟩ = −|1⟩', () {
      final t = executor.trace(
          program([u(0, SelectedGateType.x), u(1, SelectedGateType.z)]));
      expectState(t.finalSnapshot, [c(0), c(-1)]);
      expect(t.finalSnapshot.phase(1), closeTo(math.pi, 1e-12));
      expect(t.finalSnapshot.phase(0), isNull,
          reason: 'phase of a zero amplitude is undefined');
    });

    test('Rz(π/2)|+⟩ keeps its global phase e^(−iπ/4)', () {
      final t = executor.trace(program([
        u(0, SelectedGateType.hadamard),
        u(1, SelectedGateType.rz, angle: math.pi / 2),
      ]));
      final e = Complex(math.cos(math.pi / 4), -math.sin(math.pi / 4));
      expectState(t.finalSnapshot,
          [c(s * e.real.toDouble(), s * e.imaginary.toDouble()), c(.5, .5)]);
      expect(t.finalSnapshot.phase(0), closeTo(-math.pi / 4, 1e-12));
      expect(t.finalSnapshot.relativePhase(0, 1), closeTo(math.pi / 2, 1e-12));
    });

    for (final theta in [math.pi / 3, 1.234, -2.0]) {
      test('Ry($theta)|0⟩ = cos(θ/2)|0⟩ + sin(θ/2)|1⟩; Rx gives −i sin', () {
        final ry = executor
            .trace(program([u(0, SelectedGateType.ry, angle: theta)]));
        expectState(ry.finalSnapshot,
            [c(math.cos(theta / 2)), c(math.sin(theta / 2))]);
        final rx = executor
            .trace(program([u(0, SelectedGateType.rx, angle: theta)]));
        expectState(rx.finalSnapshot,
            [c(math.cos(theta / 2)), c(0, -math.sin(theta / 2))]);
      });
    }
  });

  group('columns', () {
    test('independent operations in one column: per-operation and per-column',
        () {
      final t = executor.trace(program([
        u(0, SelectedGateType.hadamard, q: 0),
        u(0, SelectedGateType.x, q: 1),
        u(1, SelectedGateType.z, q: 0),
      ], n: 2));
      expect(t.columnSteps, hasLength(2));
      expect(t.columnSteps[0].firstOperationIndex, 0);
      expect(t.columnSteps[0].snapshotIndex, 2);
      expect(t.columnSteps[1].firstOperationIndex, 2);
      // Operation level: only H applied.
      expectState(t.snapshots[1], [c(s), c(s), c(0), c(0)]);
      // Column level: H(q0) and X(q1): (|10⟩ + |11⟩)/√2.
      expectState(t.afterColumn(0)!, [c(0), c(0), c(s), c(s)]);
      expect(t.afterColumn(5), isNull);

      // The column state does not depend on the order inside the column.
      final swapped = executor.trace(program([
        u(0, SelectedGateType.x, q: 1),
        u(0, SelectedGateType.hadamard, q: 0),
      ], n: 2));
      expectState(swapped.afterColumn(0)!, [c(0), c(0), c(s), c(s)]);
    });

    test('cursor steps by operation and by column, both directions', () {
      final t = executor.trace(program([
        u(0, SelectedGateType.hadamard, q: 0),
        u(0, SelectedGateType.hadamard, q: 1),
        u(2, SelectedGateType.cnot, q: 1, control: 0),
      ], n: 2));
      var cursor = t.cursor();
      expect(cursor.atStart, isTrue);
      cursor = cursor.nextColumn();
      expect(cursor.index, 2);
      cursor = cursor.stepForward();
      expect(cursor.atEnd, isTrue);
      expect(cursor.stepForward(), cursor, reason: 'clamped at the end');
      cursor = cursor.previousColumn();
      expect(cursor.index, 2);
      cursor = cursor.previousColumn();
      expect(cursor.atStart, isTrue);
      expect(cursor.stepBackward(), cursor, reason: 'clamped at the start');
      expect(cursor.toEnd().snapshot, same(t.finalSnapshot));
      expect(cursor.seek(1).snapshot, same(t.snapshots[1]));
    });
  });

  group('controlled operations and oracles', () {
    test('CCX and MCX flip the target only when every control is 1', () {
      final t = executor.trace(program([
        u(0, SelectedGateType.x, q: 0),
        u(0, SelectedGateType.x, q: 1),
        u(0, SelectedGateType.x, q: 3),
        u(1, SelectedGateType.ccnot, q: 2, control: 0, second: 1),
        u(2, SelectedGateType.mcx, q: 4, controls: [0, 1, 2, 3]),
        u(3, SelectedGateType.mcx, q: 4, controls: [0, 1, 2]),
      ], n: 5));
      // After the X column: q0, q1, q3 = 1 → index 0b01011 = 11.
      expect(t.afterColumn(0)!.probability(11), closeTo(1, 1e-12));
      // CCX sets q2 → 0b01111 = 15.
      expect(t.afterColumn(1)!.probability(15), closeTo(1, 1e-12));
      // 4-control MCX sets q4 → 31.
      expect(t.afterColumn(2)!.probability(31), closeTo(1, 1e-12));
      // 3-control MCX clears q4 again → 15.
      expect(t.finalSnapshot.probability(15), closeTo(1, 1e-12));
    });

    test('a reusable phase oracle marks |11⟩, and applied twice is undone',
        () {
      final ops = <CircuitOperation>[
        u(0, SelectedGateType.hadamard, q: 0),
        u(0, SelectedGateType.hadamard, q: 1),
        ...phaseOracle11(1),
        ...phaseOracle11(2),
      ];
      final t = executor.trace(program(ops, n: 2));
      expectState(t.afterColumn(1)!, [c(.5), c(.5), c(.5), c(-.5)]);
      expect(t.afterColumn(1)!.probabilities,
          everyElement(closeTo(.25, 1e-12)),
          reason: 'a phase oracle changes no probability');
      expectState(t.finalSnapshot, [c(.5), c(.5), c(.5), c(.5)]);
    });

    test('multi-controlled phase oracle: H·MCX·H on the target marks |1111⟩',
        () {
      // Prepare |1111⟩ components by H on all four qubits; mark with
      // H(q3) MCX(q0,q1,q2 → q3) H(q3), i.e. a 3-controlled Z.
      final ops = <CircuitOperation>[
        for (var q = 0; q < 4; q++) u(0, SelectedGateType.hadamard, q: q),
        u(1, SelectedGateType.hadamard, q: 3),
        u(2, SelectedGateType.mcx, q: 3, controls: [0, 1, 2]),
        u(3, SelectedGateType.hadamard, q: 3),
      ];
      final t = executor.trace(program(ops, n: 4));
      for (var i = 0; i < 16; i++) {
        expect(t.finalSnapshot.amplitude(i).real,
            closeTo(i == 15 ? -.25 : .25, 1e-12));
        expect(t.finalSnapshot.amplitude(i).imaginary, closeTo(0, 1e-12));
      }
    });
  });

  group('agreement with the existing simulator', () {
    final fixtures = <String, CircuitProgram Function()>{
      'Bell': () => program([
            u(0, SelectedGateType.hadamard),
            u(1, SelectedGateType.cnot, q: 1, control: 0),
          ], n: 2),
      'rotations and phases': () => program([
            u(0, SelectedGateType.ry, q: 0, angle: .7),
            u(0, SelectedGateType.rx, q: 1, angle: -1.3),
            u(0, SelectedGateType.t, q: 2),
            u(1, SelectedGateType.cy, q: 2, control: 0),
            u(2, SelectedGateType.rz, q: 1, angle: 2.1),
            u(2, SelectedGateType.y, q: 0),
            u(3, SelectedGateType.cz, q: 0, control: 2),
            u(4, SelectedGateType.ccnot, q: 1, control: 2, second: 0),
            u(5, SelectedGateType.s, q: 1),
          ], n: 3),
      'MCX across five qubits': () => program([
            for (var q = 0; q < 5; q++) u(0, SelectedGateType.hadamard, q: q),
            u(1, SelectedGateType.mcx, q: 2, controls: [4, 0, 3]),
            u(2, SelectedGateType.rz, q: 4, angle: .3),
            u(3, SelectedGateType.mcx, q: 0, controls: [1, 2, 3, 4]),
          ], n: 5),
    };
    fixtures.forEach((name, build) {
      test('$name: final snapshot equals QuantumCircuit.runSimulation', () {
        final p = build();
        final t = executor.trace(p);
        expectState(t.finalSnapshot, matrixSimulator(p), tol: 1e-10);
        expectState(t.finalSnapshot, executor.runShot(p).quantumState);
      });
    });
  });

  group('measurement', () {
    CircuitProgram measuredPlus() => program([
          u(0, SelectedGateType.hadamard),
          meas(1),
          u(2, SelectedGateType.hadamard),
        ], c: 1);

    test('forced branches record outcome, probability and collapsed state',
        () {
      for (final outcome in [0, 1]) {
        final t = executor.trace(measuredPlus(), forcedOutcomes: [outcome]);
        final m = t.snapshots[2];
        expect(m.measurement!.outcome, outcome);
        expect(m.measurement!.probability, closeTo(.5, 1e-12));
        expect(m.measurement!.wasForced, isTrue);
        expect(m.classicalState.bits, [outcome]);
        expectState(m, outcome == 0 ? [c(1), c(0)] : [c(0), c(1)]);
        expectState(
            t.finalSnapshot, outcome == 0 ? [c(s), c(s)] : [c(s), c(-s)]);
        expect(t.trajectoryProbability, closeTo(.5, 1e-12));
        expect(t.isDeterministic, isFalse);
        expect(t.isUnitary, isFalse);
        expect(t.deterministicPrefixLength, 1);
      }
    });

    test('stepping back through a measurement returns the recorded state', () {
      final t = executor.trace(measuredPlus(), forcedOutcomes: [1]);
      final back = t.cursor().toEnd().stepBackward().stepBackward();
      expect(back.index, 1);
      // The pre-measurement superposition, not the collapsed |1⟩.
      expectState(back.snapshot, [c(s), c(s)]);
      expect(back.snapshot.classicalState.bits, [null]);
    });

    test('sampled trajectory uses the same draws as runShot', () {
      for (final draw in [.1, .9]) {
        final traced =
            CircuitExecutor(nextDouble: () => draw).trace(measuredPlus());
        final shot =
            CircuitExecutor(nextDouble: () => draw).runShot(measuredPlus());
        expect(traced.finalSnapshot.classicalState.label,
            shot.classicalState.label);
        expectState(traced.finalSnapshot, shot.quantumState);
        expect(traced.snapshots[2].measurement!.wasForced, isFalse);
      }
    });

    test('certain measurement consumes no draw and keeps the trace exact', () {
      var draws = 0;
      final t = CircuitExecutor(nextDouble: () {
        draws++;
        return .5;
      }).trace(program([u(0, SelectedGateType.x), meas(1)], c: 1));
      expect(draws, 0);
      expect(t.isDeterministic, isTrue);
      expect(t.snapshots[2].measurement!.wasCertain, isTrue);
      expect(t.trajectoryProbability, 1);
    });

    test('Bell measurement collapses the partner qubit in the recorded state',
        () {
      final t = executor.trace(
          program([
            u(0, SelectedGateType.hadamard),
            u(1, SelectedGateType.cnot, q: 1, control: 0),
            meas(2, q: 0, c: 0),
            meas(3, q: 1, c: 1),
          ], n: 2, c: 2),
          forcedOutcomes: [1, 1]);
      expectState(t.snapshots[3], [c(0), c(0), c(0), c(1)]);
      expect(t.snapshots[4].measurement!.wasCertain, isTrue);
      expect(t.trajectoryProbability, closeTo(.5, 1e-12));
      expect(t.finalSnapshot.classicalState.label, '11');
    });

    test('impossible or malformed forced outcomes are rejected', () {
      final certain = program([u(0, SelectedGateType.x), meas(1)], c: 1);
      expect(() => executor.trace(certain, forcedOutcomes: [0]),
          throwsA(isA<CircuitExecutionException>()));
      expect(() => executor.trace(certain, forcedOutcomes: [1, 0]),
          throwsA(isA<CircuitExecutionException>()));
      expect(() => executor.trace(certain, forcedOutcomes: [2]),
          throwsA(isA<CircuitExecutionException>()));
    });
  });

  group('one gate → operator mapping (M1 consolidation)', () {
    final expected = <SelectedGateType, QuantumMatrix>{
      SelectedGateType.hadamard: QuantumMatrix.hadamard(),
      SelectedGateType.s: QuantumMatrix.phaseS(),
      SelectedGateType.t: QuantumMatrix.t(),
      SelectedGateType.x: QuantumMatrix.pauliX(),
      SelectedGateType.y: QuantumMatrix.pauliY(),
      SelectedGateType.z: QuantumMatrix.pauliZ(),
      SelectedGateType.cnot: QuantumMatrix.pauliX(),
      SelectedGateType.ccnot: QuantumMatrix.pauliX(),
      SelectedGateType.mcx: QuantumMatrix.pauliX(),
      SelectedGateType.cy: QuantumMatrix.pauliY(),
      SelectedGateType.cz: QuantumMatrix.pauliZ(),
      SelectedGateType.rx: QuantumMatrix.rx(.4),
      SelectedGateType.ry: QuantumMatrix.ry(.4),
      SelectedGateType.rz: QuantumMatrix.rz(.4),
    };
    test('matches the gate factories for every unitary type', () {
      expected.forEach((type, matrix) {
        expect(
            QuantumMatrix.targetOperatorFor(type, angle: .4)!
                .almostEqualTo(matrix, tolerance: 0),
            isTrue,
            reason: '$type');
      });
      for (final type in [
        SelectedGateType.none,
        SelectedGateType.measureZ,
        SelectedGateType.delete,
        SelectedGateType.draggedGate,
      ]) {
        expect(QuantumMatrix.targetOperatorFor(type), isNull);
      }
      expect(() => QuantumMatrix.targetOperatorFor(SelectedGateType.rx),
          throwsArgumentError);
    });
    test('Bloch Explorer keeps its π/2 default and single-qubit scope', () {
      expect(
          singleQubitGateMatrix(SelectedGateType.ry)!
              .almostEqualTo(QuantumMatrix.ry(math.pi / 2), tolerance: 0),
          isTrue);
      expect(singleQubitGateMatrix(SelectedGateType.cnot), isNull);
      expect(singleQubitGateMatrix(SelectedGateType.measureZ), isNull);
    });
  });

  test('snapshots are immutable', () {
    final t = executor.trace(program([u(0, SelectedGateType.x)]));
    expect(() => t.snapshots.add(t.initial), throwsUnsupportedError);
    expect(() => t.finalSnapshot.amplitudes[0] = c(0), throwsUnsupportedError);
  });
}

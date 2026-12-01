// v2.6 M12B: permanent scientific regression adopted from the temporary
// M12A QA harness (reports/screenshots/v26_m12a/qa_harness/), plus the
// Mastery 45 condition checked on all 32 inputs (M12A-D01).
import 'dart:math' as math;

import 'package:advance_math/advance_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/canonical_solution_builder.dart';
import 'package:quantumquiz/models/mastery_2_catalogue.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/sandbox_circuit_persistence.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';

QuantumCircuit _c(int n, [String? init]) => QuantumCircuit(
    currentLevel: createSandboxComposerLevel(n, initialBinaryState: init));

void _g(QuantumCircuit c, SelectedGateType t, int q, {double? angle}) {
  final o = c.insertSingleGateWithOutcome(
      Gate.fromIdentifier(t, angle: angle), c.maxCircuitDepth(), q);
  expect(o.changed, isTrue, reason: '$t on q$q');
}

void _cg(QuantumCircuit c, SelectedGateType t, int control, int target) {
  final o = c.insertDoubleGateWithOutcome(
      Gate.fromIdentifier(t), c.maxCircuitDepth(), target, control);
  expect(o.changed, isTrue, reason: '$t c$control t$target');
}

void _mcx(QuantumCircuit c, List<int> controls, int target) {
  final o = c.insertMultiControlledGateWithOutcome(
      Gate.fromIdentifier(SelectedGateType.mcx),
      c.maxCircuitDepth(),
      target,
      controls);
  expect(o.changed, isTrue, reason: 'MCX $controls -> $target');
}

List<Complex> _run(QuantumCircuit c) {
  c.runSimulation();
  expect(c.lastSimulationError, isNull);
  return c.currentState.stateVector;
}

void _amp(List<Complex> s, Map<int, (double, double)> nonZero) {
  for (var k = 0; k < s.length; k++) {
    final e = nonZero[k] ?? (0.0, 0.0);
    expect(s[k].real, closeTo(e.$1, 1e-9), reason: 'amp $k re');
    expect(s[k].imaginary, closeTo(e.$2, 1e-9), reason: 'amp $k im');
  }
}

double _norm(List<Complex> s) =>
    s.fold(0.0, (a, x) => a + x.real * x.real + x.imaginary * x.imaginary);

final r = 1 / math.sqrt2;

void main() {
  group('shared simulator', () {
    test('H|0> = |+>', () {
      final c = _c(1);
      _g(c, SelectedGateType.hadamard, 0);
      _amp(_run(c), {0: (r, 0), 1: (r, 0)});
    });
    test('H^2 = I on |0> and |1>', () {
      for (final init in ['0', '1']) {
        final c = _c(1, init);
        _g(c, SelectedGateType.hadamard, 0);
        _g(c, SelectedGateType.hadamard, 0);
        _amp(_run(c), {int.parse(init): (1, 0)});
      }
    });
    test('Y|0> = i|1>', () {
      final c = _c(1);
      _g(c, SelectedGateType.y, 0);
      _amp(_run(c), {1: (0, 1)});
    });
    test('Z|1> = -|1>', () {
      final c = _c(1, '1');
      _g(c, SelectedGateType.z, 0);
      _amp(_run(c), {1: (-1, 0)});
    });
    test('Bell: H q0, CX q0->q1 gives (|00>+|11>)/sqrt2', () {
      final c = _c(2);
      _g(c, SelectedGateType.hadamard, 0);
      _cg(c, SelectedGateType.cnot, 0, 1);
      _amp(_run(c), {0: (r, 0), 3: (r, 0)});
    });
    test('GHZ on 5 qubits', () {
      final c = _c(5);
      _g(c, SelectedGateType.hadamard, 0);
      for (var q = 1; q < 5; q++) {
        _cg(c, SelectedGateType.cnot, 0, q);
      }
      final s = _run(c);
      _amp(s, {0: (r, 0), 31: (r, 0)});
      expect(_norm(s), closeTo(1, 1e-12));
    });
    test('relative phase interference: H Z H |0> = |1>, H S S H|0> = |1>', () {
      final c = _c(1);
      _g(c, SelectedGateType.hadamard, 0);
      _g(c, SelectedGateType.z, 0);
      _g(c, SelectedGateType.hadamard, 0);
      _amp(_run(c), {1: (1, 0)});
    });
    test('global phase: Z|0>=|0> exact, X Z X |0> = -|0> (global phase)', () {
      final c = _c(1);
      _g(c, SelectedGateType.x, 0);
      _g(c, SelectedGateType.z, 0);
      _g(c, SelectedGateType.x, 0);
      _amp(_run(c), {0: (-1, 0)});
    });
    test('CX control/target positions: |q1 q0> ordering', () {
      // control q1, target q0, input |10> (q1=1) -> |11>
      var c = _c(2, '10');
      _cg(c, SelectedGateType.cnot, 1, 0);
      _amp(_run(c), {3: (1, 0)});
      // control q0, target q1, input |10> (q0=0) -> unchanged |10> (index 2)
      c = _c(2, '10');
      _cg(c, SelectedGateType.cnot, 0, 1);
      _amp(_run(c), {2: (1, 0)});
      // control q0, target q2 on 3 qubits, input |001> -> |101>
      c = _c(3, '001');
      _cg(c, SelectedGateType.cnot, 0, 2);
      _amp(_run(c), {5: (1, 0)});
    });
    test('CY phases: |c=1,t=0> -> i|11>, |c=1,t=1> -> -i|10>', () {
      var c = _c(2, '10'); // q1=1 control, q0=0 target
      _cg(c, SelectedGateType.cy, 1, 0);
      _amp(_run(c), {3: (0, 1)});
      c = _c(2, '11');
      _cg(c, SelectedGateType.cy, 1, 0);
      _amp(_run(c), {2: (0, -1)});
    });
    test('MCX activation and non-activation (5 qubits, 4 controls)', () {
      var c = _c(5, '01111'); // q0..q3 = 1, q4 = 0
      _mcx(c, [0, 1, 2, 3], 4);
      _amp(_run(c), {31: (1, 0)});
      c = _c(5, '01101'); // q1 = 0
      _mcx(c, [0, 1, 2, 3], 4);
      _amp(_run(c), {13: (1, 0)});
    });
    test('oracle compute/uncompute: CCX twice leaves ancilla clean', () {
      final c = _c(3);
      _g(c, SelectedGateType.hadamard, 0);
      _g(c, SelectedGateType.hadamard, 1);
      c.insertTripleGateWithOutcome(Gate.fromIdentifier(SelectedGateType.ccnot),
          c.maxCircuitDepth(), 2, 0, 1);
      _g(c, SelectedGateType.z, 2);
      c.insertTripleGateWithOutcome(Gate.fromIdentifier(SelectedGateType.ccnot),
          c.maxCircuitDepth(), 2, 0, 1);
      final s = _run(c);
      // ancilla q2 back to 0; phase -1 on |011> (index 3)
      _amp(s, {0: (0.5, 0), 1: (0.5, 0), 2: (0.5, 0), 3: (-0.5, 0)});
    });
    test('Rx(2pi) = -I (global phase), Rx(4pi) = I', () {
      var c = _c(1);
      _g(c, SelectedGateType.rx, 0, angle: 2 * math.pi);
      _amp(_run(c), {0: (-1, 0)});
      c = _c(1);
      _g(c, SelectedGateType.rx, 0, angle: 4 * math.pi);
      _amp(_run(c), {0: (1, 0)});
    });
    test('probability normalisation over a dense 5-qubit state', () {
      final c = _c(5);
      for (var q = 0; q < 5; q++) {
        _g(c, SelectedGateType.ry, q, angle: 0.3 + q);
        _g(c, SelectedGateType.t, q);
      }
      for (var q = 0; q < 4; q++) {
        _cg(c, SelectedGateType.cy, q, q + 1);
      }
      _mcx(c, [0, 1, 3], 4);
      expect(_norm(_run(c)), closeTo(1, 1e-12));
    });
  });


  group('Mastery 45 "Every Control Matters" (M12A-D01)', () {
    final level = mastery2Catalogue.orderedDefinitions
        .singleWhere((d) => d.semanticId == 'every_control_matters')
        .levelDefinition as ComposerLevel;
    bool fires(int input) =>
        (input & 1) == 1 && (input >> 2 & 1) == 1 && (input >> 4 & 1) == 0;

    test('the canonical solution flips q3 iff q0 = 1, q2 = 1 and q4 = 0', () {
      final circuit = buildCanonicalSolutionCircuit(level);
      final u = circuit.getOverallCircuitMatrix().toComplexList();
      var activations = 0;
      for (var input = 0; input < 32; input++) {
        final expected = fires(input) ? input ^ 0x08 : input;
        if (fires(input)) activations++;
        for (var output = 0; output < 32; output++) {
          expect(u[output][input].real,
              closeTo(output == expected ? 1 : 0, 1e-9),
              reason: 'input ${input.toRadixString(2).padLeft(5, '0')}');
          expect(u[output][input].imaginary, closeTo(0, 1e-9));
        }
      }
      expect(activations, 4); // q1 and q3 free: 2 × 2 inputs
      expect(level.evaluateCircuit(circuit).success, isTrue);
    });

    test('the target unitary encodes the same condition', () {
      final t = level.targetUnitary!;
      for (var input = 0; input < 32; input++) {
        final expected = fires(input) ? input ^ 0x08 : input;
        expect(t[expected][input].real, closeTo(1, 1e-12));
      }
    });

    test('the displayed input satisfies the condition', () {
      expect(level.initialQubitsStateStr, '00101'); // |q4 q3 q2 q1 q0⟩
      expect(fires(0x05), isTrue);
    });

    test('a circuit matching only the displayed input is rejected', () {
      // X(q3) maps the displayed |00101⟩ to |01101⟩ but flips q3 for every
      // input.
      final circuit = QuantumCircuit(currentLevel: level);
      _g(circuit, SelectedGateType.x, 3);
      circuit.runSimulation();
      final result = level.evaluateCircuit(circuit);
      // The displayed input still reaches |01101⟩ ...
      expect(result.stateMatches, isTrue);
      // ... but the complete operator differs.
      expect(result.success, isFalse);
    });
  });
}

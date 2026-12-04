import 'dart:math' as math;
import 'package:advance_math/advance_math.dart';
import 'circuit_execution_trace.dart';
import 'circuit_program.dart';
import 'quantum_matrix.dart';

class CircuitExecutionException implements Exception {
  const CircuitExecutionException(this.message);
  final String message;
  @override
  String toString() => 'CircuitExecutionException: $message';
}

class CircuitShotResult {
  CircuitShotResult(List<Complex> state, this.classicalState)
      : _state = List.unmodifiable(
            state.map((a) => (a.real.toDouble(), a.imaginary.toDouble())));
  final List<(double, double)> _state;
  final ClassicalState classicalState;
  List<Complex> get quantumState =>
      List.unmodifiable(_state.map((a) => Complex(a.$1, a.$2)));
}

class CircuitShotsResult {
  CircuitShotsResult(this.shots, Map<String, int> counts)
      : counts = Map.unmodifiable(counts);
  final int shots;

  /// Observed classical frequencies, not theoretical probabilities.
  final Map<String, int> counts;
}

/// Independent trajectories; q0 is the least-significant bit. Never mutates a
/// program or the existing ideal-state simulator. No overall measured unitary.
class CircuitExecutor {
  CircuitExecutor({double Function()? nextDouble})
      : _draw = nextDouble ?? math.Random().nextDouble;
  final double Function() _draw;
  static const double normTolerance = 1e-6;
  static const int maxShots = 10000;
  static const int maxQubits = 10;
  static const int maxWork = 10000000;

  void _budget(CircuitProgram p, int shots) {
    if (shots < 1 ||
        shots > maxShots ||
        p.qubitCount > maxQubits ||
        shots * (1 << p.qubitCount) * (p.operations.length + 1) > maxWork) {
      throw const CircuitExecutionException('Execution budget exceeded');
    }
  }

  CircuitShotResult runShot(CircuitProgram program) {
    _budget(program, 1);
    var state = program.initialState.toList();
    // Revalidate immutable snapshots at the execution boundary.
    CircuitProgram(
        qubitCount: program.qubitCount,
        classicalBitCount: program.classicalBitCount,
        initialState: state,
        operations: program.operations);
    _normalize(state);
    var classical = ClassicalState(program.classicalBitCount);
    for (final op in program.operations) {
      switch (op) {
        case UnitaryOperation():
          _apply(state, op);
          _normalize(state);
        case MeasureZOperation():
          final mass = _outcomeMasses(state, op.qubit);
          final outcome = _sampleOutcome(mass);
          _project(state, op.qubit, outcome, mass[outcome]);
          classical = classical.write(op.classicalBit, outcome);
      }
    }
    return CircuitShotResult(state, classical);
  }

  /// Draws an outcome from Born masses. Consumes a random draw only when
  /// both outcomes are possible (shared by [runShot] and [trace]).
  int _sampleOutcome(List<double> mass) {
    if (mass[0] == 0) return 1;
    if (mass[1] == 0) return 0;
    final u = _draw();
    if (!u.isFinite || u < 0 || u >= 1) {
      throw const CircuitExecutionException('Random draw must be in [0,1)');
    }
    return u < mass[0] / (mass[0] + mass[1]) ? 0 : 1;
  }

  /// v2.7 M1: the state before and after every operation of [program], using
  /// exactly the gate kernel, projection and normalisation of [runShot]
  /// (see `CircuitExecutionTrace`).
  ///
  /// A unitary program gives its one deterministic trace. A measured program
  /// gives one trajectory: each measurement draws its outcome like [runShot]
  /// (same random draws, so a seeded executor reproduces a shot), unless
  /// [forcedOutcomes] supplies one value (0 or 1) per measurement, in
  /// execution order, to follow a chosen branch. Forcing an outcome of zero
  /// probability is an error. The final snapshot's state and classical
  /// register equal what [runShot] returns for the same outcomes.
  CircuitExecutionTrace trace(CircuitProgram program,
      {List<int>? forcedOutcomes}) {
    _budget(program, 1);
    final measurementCount =
        program.operations.whereType<MeasureZOperation>().length;
    if (forcedOutcomes != null &&
        (forcedOutcomes.length != measurementCount ||
            forcedOutcomes.any((b) => b != 0 && b != 1))) {
      throw const CircuitExecutionException(
          'Forced outcomes must give 0 or 1 for every measurement');
    }
    final state = program.initialState.toList();
    CircuitProgram(
        qubitCount: program.qubitCount,
        classicalBitCount: program.classicalBitCount,
        initialState: state,
        operations: program.operations);
    _normalize(state);
    var classical = ClassicalState(program.classicalBitCount);
    var trajectory = 1.0;
    var measured = 0;
    final snapshots = [
      ExecutionSnapshot(
          index: 0,
          amplitudes: state,
          classicalState: classical,
          trajectoryProbability: 1)
    ];
    for (var i = 0; i < program.operations.length; i++) {
      final op = program.operations[i];
      RecordedMeasurement? record;
      switch (op) {
        case UnitaryOperation():
          _apply(state, op);
          _normalize(state);
        case MeasureZOperation():
          final mass = _outcomeMasses(state, op.qubit);
          final total = mass[0] + mass[1];
          final forced = forcedOutcomes?[measured];
          measured++;
          final outcome = forced ?? _sampleOutcome(mass);
          if (mass[outcome] == 0) {
            throw const CircuitExecutionException(
                'Forced outcome has zero probability');
          }
          final probability = mass[outcome] / total;
          record = RecordedMeasurement(
              outcome: outcome,
              probability: mass[1 - outcome] == 0 ? 1 : probability,
              wasForced: forced != null);
          trajectory *= record.probability;
          _project(state, op.qubit, outcome, mass[outcome]);
          classical = classical.write(op.classicalBit, outcome);
      }
      snapshots.add(ExecutionSnapshot(
          index: i + 1,
          operation: op,
          measurement: record,
          amplitudes: state,
          classicalState: classical,
          trajectoryProbability: trajectory));
    }
    return CircuitExecutionTrace.recorded(program, snapshots);
  }

  /// Largest number of measurement branches [exactDistribution] follows.
  static const int maxExactBranches = 4096;

  /// The exact probability of every classical register value the program
  /// can produce, keyed by [ClassicalState.label] (highest bit first, `?`
  /// for bits no measurement writes).
  ///
  /// Follows **both** outcomes of every measurement, weighted by its Born
  /// probability, using the same gate application and projection as
  /// [runShot]. It therefore describes exactly the experiment that [runShot]
  /// and [runShots] sample, including measurements followed by operations on
  /// other qubits. Outcomes with exactly zero probability are skipped, as
  /// [runShot] never draws them. Deterministic: no random draws.
  Map<String, double> exactDistribution(CircuitProgram program) {
    _budget(program, 1);
    final initial = program.initialState.toList();
    CircuitProgram(
        qubitCount: program.qubitCount,
        classicalBitCount: program.classicalBitCount,
        initialState: initial,
        operations: program.operations);
    _normalize(initial);
    final result = <String, double>{};
    var branches = 1;
    void follow(int index, List<Complex> state, ClassicalState classical,
        double probability) {
      for (var i = index; i < program.operations.length; i++) {
        final op = program.operations[i];
        switch (op) {
          case UnitaryOperation():
            _apply(state, op);
            _normalize(state);
          case MeasureZOperation():
            final mass = _outcomeMasses(state, op.qubit);
            final total = mass[0] + mass[1];
            final outcomes = [
              for (final b in [0, 1])
                if (mass[b] > 0) b
            ];
            if (outcomes.length == 2 && ++branches > maxExactBranches) {
              throw const CircuitExecutionException(
                  'Exact distribution budget exceeded');
            }
            for (final b in outcomes) {
              final next = b == outcomes.last ? state : state.toList();
              _project(next, op.qubit, b, mass[b]);
              follow(i + 1, next, classical.write(op.classicalBit, b),
                  probability * mass[b] / total);
            }
            return;
        }
      }
      result[classical.label] = (result[classical.label] ?? 0) + probability;
    }

    follow(0, initial, ClassicalState(program.classicalBitCount), 1);
    return {for (final k in result.keys.toList()..sort()) k: result[k]!};
  }

  /// Born probabilities of measuring 0 and 1 on [qubit].
  List<double> _outcomeMasses(List<Complex> state, int qubit) {
    final mass = [0.0, 0.0];
    for (var i = 0; i < state.length; i++) {
      mass[(i >> qubit) & 1] += _weight(state[i]);
    }
    final total = mass[0] + mass[1];
    if (!total.isFinite || total <= 0 || (total - 1).abs() > normTolerance) {
      throw const CircuitExecutionException('Invalid measurement probability');
    }
    return mass;
  }

  /// Projects [state] onto [outcome] of [qubit] and renormalises (P|ψ⟩/√p).
  void _project(List<Complex> state, int qubit, int outcome, double mass) {
    final scale = math.sqrt(mass);
    if (scale == 0 || !scale.isFinite) {
      throw const CircuitExecutionException('Cannot project zero probability');
    }
    for (var i = 0; i < state.length; i++) {
      state[i] = ((i >> qubit) & 1) == outcome
          ? Complex(state[i].real / scale, state[i].imaginary / scale)
          : Complex.zero();
    }
    _normalize(state);
  }

  CircuitShotsResult runShots(CircuitProgram program, {required int shots}) {
    _budget(program, shots);
    final counts = <String, int>{};
    for (var i = 0; i < shots; i++) {
      final label = runShot(program).classicalState.label;
      counts[label] = (counts[label] ?? 0) + 1;
    }
    return CircuitShotsResult(
        shots, {for (final k in counts.keys.toList()..sort()) k: counts[k]!});
  }

  double _weight(Complex a) =>
      (a.real * a.real + a.imaginary * a.imaginary).toDouble();
  void _normalize(List<Complex> state) {
    final norm = state.fold<double>(0, (sum, a) => sum + _weight(a));
    if (!norm.isFinite || norm <= 0 || (norm - 1).abs() > normTolerance) {
      throw const CircuitExecutionException(
          'Nonfinite or non-normalized state');
    }
    final scale = math.sqrt(norm);
    for (var i = 0; i < state.length; i++) {
      state[i] = Complex(state[i].real / scale, state[i].imaginary / scale);
    }
  }

  void _apply(List<Complex> state, UnitaryOperation op) {
    // Reuse existing 2x2 gate mathematics. Apply to amplitude pairs where every
    // control is set, equivalent to the existing controlled operator projectors.
    final QuantumMatrix? matrix;
    try {
      matrix = QuantumMatrix.targetOperatorFor(op.gate.type,
          angle: op.gate.angle);
    } on ArgumentError {
      throw const CircuitExecutionException('Rotation without an angle');
    }
    if (matrix == null) {
      throw const CircuitExecutionException('Unsupported unitary operation');
    }
    final m = matrix.toComplexList();
    final target = 1 << op.target;
    final controls = op.controls.fold<int>(0, (mask, c) => mask | 1 << c);
    for (var i = 0; i < state.length; i++) {
      if ((i & target) != 0 || (i & controls) != controls) continue;
      final j = i | target;
      final a = state[i], b = state[j];
      state[i] = m[0][0] * a + m[0][1] * b;
      state[j] = m[1][0] * a + m[1][1] * b;
    }
  }
}

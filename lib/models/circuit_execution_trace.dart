import 'dart:math' as math;

import 'package:advance_math/advance_math.dart';
import 'package:flutter/foundation.dart';

import 'circuit_program.dart';

/// v2.7 M1: the execution-timeline foundation.
///
/// A [CircuitExecutionTrace] records the register state **before any
/// operation** and **after every operation** of one [CircuitProgram]. It is
/// produced by `CircuitExecutor.trace`, which uses the executor's own gate
/// kernel, measurement projection and normalisation, so there is no second
/// simulator. Nothing here edits a circuit or a session.
///
/// Two granularities share one list of snapshots:
///
/// * **operation by operation:** `snapshots[k]` is the state after the first
///   `k` operations, in program (execution) order; `snapshots[0]` is the
///   initial state;
/// * **column by column:** [columnSteps] marks the snapshot after the last
///   operation of each occupied circuit column. Operations inside one column
///   act on disjoint qubits, so the column state does not depend on their
///   order (only the operation-level intermediate states do).
///
/// **Unitary programs** give one deterministic trace.
///
/// **Measured programs** give one *trajectory*: each measurement either
/// draws an outcome (as `runShot` does) or follows a caller-chosen outcome.
/// The trace records the outcome, its conditional probability and the
/// collapsed state. Measurement is not reversible, so stepping backward
/// through a measurement returns the **recorded** pre-measurement snapshot;
/// it is never recomputed by "un-measuring".
@immutable
class CircuitExecutionTrace {
  /// Built by `CircuitExecutor.trace`; [snapshots] must hold the initial
  /// state followed by one snapshot per operation of [program].
  CircuitExecutionTrace.recorded(
      this.program, List<ExecutionSnapshot> snapshots)
      : snapshots = List.unmodifiable(snapshots),
        columnSteps = List.unmodifiable(_columnSteps(program)) {
    if (this.snapshots.length != program.operations.length + 1) {
      throw ArgumentError('One snapshot per operation, plus the initial one');
    }
  }

  /// The immutable program this trace executed.
  final CircuitProgram program;

  /// `operations.length + 1` snapshots; index 0 is the initial state.
  final List<ExecutionSnapshot> snapshots;

  /// One entry per occupied circuit column, in order.
  final List<ColumnStep> columnSteps;

  ExecutionSnapshot get initial => snapshots.first;
  ExecutionSnapshot get finalSnapshot => snapshots.last;
  int get operationCount => snapshots.length - 1;

  /// True when the program has no measurement: replaying it always gives
  /// this exact trace.
  bool get isUnitary => program.isUnitary;

  /// True when no measurement in this trajectory had two possible outcomes,
  /// so the same trace is obtained on every run.
  bool get isDeterministic =>
      snapshots.every((s) => s.measurement?.wasCertain ?? true);

  /// Probability of this whole trajectory: the product of the conditional
  /// probabilities of its measurement outcomes (1 for unitary programs).
  double get trajectoryProbability => finalSnapshot.trajectoryProbability;

  /// Snapshot after column [column] (a circuit column index), or null when
  /// that column holds no operation.
  ExecutionSnapshot? afterColumn(int column) {
    for (final step in columnSteps) {
      if (step.column == column) return snapshots[step.snapshotIndex];
    }
    return null;
  }

  /// Index of the last unitary-only prefix: snapshots `0..n` can be
  /// reproduced without any measurement. Equals [operationCount] for
  /// unitary programs.
  int get deterministicPrefixLength {
    final first =
        program.operations.indexWhere((o) => o is MeasureZOperation);
    return first < 0 ? operationCount : first;
  }

  ExecutionCursor cursor() => ExecutionCursor._(this, 0);

  static List<ColumnStep> _columnSteps(CircuitProgram program) {
    final steps = <ColumnStep>[];
    final ops = program.operations;
    for (var i = 0; i < ops.length; i++) {
      final last = i == ops.length - 1 || ops[i + 1].column != ops[i].column;
      if (last) {
        final firstIndex = steps.isEmpty ? 0 : steps.last.snapshotIndex;
        steps.add(ColumnStep(
            column: ops[i].column,
            firstOperationIndex: firstIndex,
            snapshotIndex: i + 1));
      }
    }
    return steps;
  }
}

/// The operations `[firstOperationIndex, snapshotIndex)` form one circuit
/// column; `snapshots[snapshotIndex]` is the state after it.
@immutable
class ColumnStep {
  const ColumnStep(
      {required this.column,
      required this.firstOperationIndex,
      required this.snapshotIndex});
  final int column;
  final int firstOperationIndex;
  final int snapshotIndex;
}

/// One measurement as it happened in a trajectory.
@immutable
class RecordedMeasurement {
  const RecordedMeasurement(
      {required this.outcome,
      required this.probability,
      required this.wasForced});

  /// 0 or 1.
  final int outcome;

  /// Born probability of [outcome] given the state just before it.
  final double probability;

  /// The caller chose the outcome instead of drawing it.
  final bool wasForced;

  /// The other outcome was impossible.
  bool get wasCertain => probability >= 1;
}

/// The register state at one point of a trace. Amplitudes are kept exactly
/// as the executor produced them: global phase included, never rounded or
/// canonicalised.
@immutable
class ExecutionSnapshot {
  ExecutionSnapshot(
      {required this.index,
      required List<Complex> amplitudes,
      required this.classicalState,
      required this.trajectoryProbability,
      this.operation,
      this.measurement})
      : _amplitudes = List.unmodifiable(
            amplitudes.map((a) => (a.real.toDouble(), a.imaginary.toDouble())));

  /// Number of operations applied (0 for the initial state).
  final int index;

  /// The operation that produced this snapshot; null for the initial one.
  final CircuitOperation? operation;

  /// Set when [operation] is a measurement.
  final RecordedMeasurement? measurement;

  /// Classical register after [operation].
  final ClassicalState classicalState;

  /// Product of the measurement probabilities so far.
  final double trajectoryProbability;

  final List<(double, double)> _amplitudes;

  bool get isInitial => operation == null;
  int get dimension => _amplitudes.length;

  /// Amplitude of basis index [i] (q0 is bit 0).
  Complex amplitude(int i) => Complex(_amplitudes[i].$1, _amplitudes[i].$2);

  List<Complex> get amplitudes =>
      List.unmodifiable(_amplitudes.map((a) => Complex(a.$1, a.$2)));

  /// |amplitude|², the Born probability of basis index [i].
  double probability(int i) {
    final (re, im) = _amplitudes[i];
    return re * re + im * im;
  }

  List<double> get probabilities =>
      List.unmodifiable([for (var i = 0; i < dimension; i++) probability(i)]);

  /// arg(amplitude) in (−π, π], or null when the amplitude is (numerically)
  /// zero and its phase is undefined.
  double? phase(int i, {double zeroTolerance = 1e-12}) {
    final (re, im) = _amplitudes[i];
    if (re * re + im * im <= zeroTolerance * zeroTolerance) return null;
    return math.atan2(im, re);
  }

  /// arg(amplitude j) − arg(amplitude i), wrapped to (−π, π]. This is
  /// independent of the global phase. Null when either amplitude is zero.
  double? relativePhase(int i, int j) {
    final a = phase(i), b = phase(j);
    if (a == null || b == null) return null;
    var d = b - a;
    while (d <= -math.pi) {
      d += 2 * math.pi;
    }
    while (d > math.pi) {
      d -= 2 * math.pi;
    }
    return d;
  }

  /// Probability that [qubit] reads 1 in this state (single-qubit marginal).
  double probabilityOfOne(int qubit) {
    var p = 0.0;
    for (var i = 0; i < dimension; i++) {
      if ((i >> qubit) & 1 == 1) p += probability(i);
    }
    return p;
  }
}

/// An immutable position in a trace, for forward/backward navigation by
/// operation or by column. A playback UI (v2.7 M2) owns timing; the cursor
/// only answers "where am I and what is the state".
@immutable
class ExecutionCursor {
  const ExecutionCursor._(this.trace, this.index);
  final CircuitExecutionTrace trace;

  /// Snapshot index: number of operations applied.
  final int index;

  ExecutionSnapshot get snapshot => trace.snapshots[index];
  bool get atStart => index == 0;
  bool get atEnd => index == trace.operationCount;

  ExecutionCursor _at(int i) =>
      ExecutionCursor._(trace, i.clamp(0, trace.operationCount));

  ExecutionCursor toStart() => _at(0);
  ExecutionCursor toEnd() => _at(trace.operationCount);
  ExecutionCursor seek(int snapshotIndex) => _at(snapshotIndex);
  ExecutionCursor stepForward() => _at(index + 1);
  ExecutionCursor stepBackward() => _at(index - 1);

  /// The first column boundary strictly after the current position.
  ExecutionCursor nextColumn() {
    for (final step in trace.columnSteps) {
      if (step.snapshotIndex > index) return _at(step.snapshotIndex);
    }
    return toEnd();
  }

  /// The last column boundary (or the initial state) strictly before the
  /// current position.
  ExecutionCursor previousColumn() {
    var target = 0;
    for (final step in trace.columnSteps) {
      if (step.snapshotIndex < index) target = step.snapshotIndex;
    }
    return _at(target);
  }

  @override
  bool operator ==(Object other) =>
      other is ExecutionCursor &&
      identical(other.trace, trace) &&
      other.index == index;

  @override
  int get hashCode => Object.hash(identityHashCode(trace), index);
}

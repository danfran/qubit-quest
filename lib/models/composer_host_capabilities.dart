import 'package:flutter/foundation.dart';

/// Which Composer features a host exposes (v2.6 M12B).
///
/// Web and native deliberately expose different feature sets: a feature is
/// offered only where the host can complete it. The shared circuit model,
/// measurement operations, simulation and persistence are unchanged; only
/// what the learner is offered differs.
@immutable
class ComposerHostCapabilities {
  const ComposerHostCapabilities({required this.executesMeasurements});

  /// The host can run a circuit containing measurements (sampled shots,
  /// post-measurement states).
  final bool executesMeasurements;

  /// Measurement placement is offered only where the result can be run
  /// (M12A-D06: the native Sandbox let learners place a measurement that
  /// could never be executed).
  bool get exposesMeasurementPlacement => executesMeasurements;

  /// The native `QuantumComposer` (Journey, Mastery, Sandbox and Notebook
  /// examples on Android and iOS): unitary simulation only. Native
  /// measurement execution is an optional future capability, not a
  /// parity requirement.
  static const nativeComposer =
      ComposerHostCapabilities(executesMeasurements: false);
}

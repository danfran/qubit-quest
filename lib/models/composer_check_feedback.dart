import 'package:quantumquiz/models/qq_level.dart';

/// Learner-facing explanation of a failed Check, derived from the level's
/// own evaluator result (shared by web and native since v2.6 M12B). It names
/// what the evaluator compares — exact state, state up to global phase, the
/// action on every input, or an explicit educational constraint — without
/// revealing a solution.
String composerCheckFailureMessage(
  ComposerLevel level,
  ComposerValidationResult result,
) {
  if (result.explicitConstraint == 'valid circuit metadata') {
    return 'Not quite yet: ${result.finalReason}';
  }
  if (result.explicitConstraint ==
      ComposerLevel.minimumLearnerGatesConstraint) {
    final minimum = level.minimumLearnerGates ?? 0;
    final required =
        minimum == 2 ? 'more than one gate' : 'at least $minimum gates';
    // M12A-D05: the state is right, the route is not what was asked.
    return 'Not quite yet. Your circuit reaches the target, but this '
        'activity asks you to add $required. Build a longer route that '
        'still ends at the target.';
  }
  return switch (level.validationMode) {
    ValidationMode.finalState => result.globalPhaseMatches
        ? 'Not quite yet. Your state differs from the target only by a '
            'global phase (an overall factor such as −1). This activity '
            'checks the exact amplitudes, so keep investigating.'
        // Platform-neutral wording (v2.6 M12D, M12C-N03): "Results" is a
        // web-only section; every host shows a current and a target state.
        : 'Not quite yet. Your final state does not match the target. '
            'Compare your current state with the target state, then keep '
            'editing.',
    ValidationMode.physicalState => 'Not quite yet. Your final state is '
        'not the target state, even allowing for a global phase. Compare '
        'the amplitudes and their relative phases with the target state.',
    // M12A-D10: say why a matching displayed state is not enough.
    ValidationMode.unitary => result.stateMatches
        ? 'Not quite yet. The displayed input produces the correct result, '
            'but your circuit does not implement the required '
            'transformation for every input. This activity checks every '
            'input state, not only the one shown.'
        : 'Not quite yet. This activity checks what the circuit does to '
            'every input state, not only the one shown. Your circuit acts '
            'differently on at least one input.',
  };
}

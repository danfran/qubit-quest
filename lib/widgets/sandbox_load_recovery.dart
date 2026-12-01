import 'package:flutter/material.dart';
import '../models/sandbox_workspace_persistence.dart';
import '../models/sandbox_program_snapshot.dart';

Future<({bool opened, SandboxProgramSnapshot? snapshot})>
    loadSandboxWithRecovery(BuildContext context,
        SandboxWorkspacePersistence owner, int qubits) async {
  var recover = false;
  while (context.mounted) {
    try {
      final snapshot =
          recover ? await owner.recover(qubits) : await owner.load(qubits);
      return (opened: context.mounted, snapshot: snapshot);
    } catch (_) {
      if (!context.mounted) break;
      final action = await showDialog<String>(
          context: context,
          builder: (context) => AlertDialog(
                title: const Text('Sandbox could not be restored'),
                content: const Text(
                    'Your saved records have been retained. Retry loading, or explicitly recover a previous saved circuit.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, 'cancel'),
                      child: const Text('Cancel')),
                  TextButton(
                      onPressed: () => Navigator.pop(context, 'recover'),
                      child: const Text('Recover previous')),
                  TextButton(
                      onPressed: () => Navigator.pop(context, 'retry'),
                      child: const Text('Retry')),
                ],
              ));
      if (action == null || action == 'cancel') break;
      recover = action == 'recover';
    }
  }
  return (opened: false, snapshot: null);
}

/// Shown instead of a state panel when the circuit contains measurements
/// that this host cannot run. No state is simulated while measurements are
/// present: the initial state is never presented as a final state.
///
/// On native (v2.6 M12B, M12A-D06) measurement placement is no longer
/// offered, but a Sandbox circuit saved earlier may still contain
/// measurements. [onRemoveMeasurements] offers a deliberate, recoverable
/// path back to a runnable circuit; nothing is removed automatically.
class UnexecutedMeasuredCircuit extends StatelessWidget {
  const UnexecutedMeasuredCircuit({
    super.key,
    this.measurementCount,
    this.onRemoveMeasurements,
  });

  final int? measurementCount;
  final VoidCallback? onRemoveMeasurements;

  @override
  Widget build(BuildContext context) {
    final remove = onRemoveMeasurements;
    if (remove == null) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Text('Circuit contains measurements and has not been executed. '
            'Only its initial state is loaded; no final state, Bloch view or sampled '
            'probabilities are available yet.'),
      );
    }
    final count = measurementCount ?? 0;
    final noun = count == 1 ? 'a measurement' : '$count measurements';
    return Padding(
      key: const ValueKey('native-measured-circuit-notice'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'This saved circuit contains $noun. Measurements can be run in '
            'the web version of Qubit Quest, not in the mobile app, so no '
            'final state, Bloch view or probabilities are shown here.',
          ),
          const SizedBox(height: 8),
          const Text('Remove the measurements to keep working with the rest '
              'of the circuit. Your gates stay in place.'),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const ValueKey('native-remove-measurements'),
            onPressed: remove,
            icon: const Icon(Icons.layers_clear_outlined, size: 18),
            label: const Text('Remove measurements'),
          ),
        ],
      ),
    );
  }
}

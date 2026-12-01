// v2.6 M12B (M12A-D06): the native Composer does not offer measurement
// placement (it cannot run measured circuits), and a Sandbox circuit saved
// with measurements is recoverable without losing anything silently.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/circuit_program.dart';
import 'package:quantumquiz/models/composer_host_capabilities.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/sandbox_circuit_persistence.dart';
import 'package:quantumquiz/models/sandbox_program_snapshot.dart';
import 'package:quantumquiz/models/sandbox_workspace_persistence.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/widgets/sandbox_load_recovery.dart';
import 'package:quantumquiz/widgets/state_vector_display.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sandbox_activation_test.dart' show FaultStorage;

const _measurementTile = ValueKey('measurement-palette');

/// H(q0) and X(q1) in column 0, a terminal measurement of q0 in column 1,
/// then Z(q1) in column 2.
SandboxProgramSnapshot _measuredProgram() {
  final c = QuantumCircuit(currentLevel: createSandboxComposerLevel(2));
  c.insertSinglePlacedGateAt(
      Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0);
  c.insertSinglePlacedGateAt(Gate.fromIdentifier(SelectedGateType.x), 0, 1);
  c.addMeasurement(column: 1, qubit: 0, classicalBit: 0);
  c.insertSinglePlacedGateAt(Gate.fromIdentifier(SelectedGateType.z), 2, 1);
  final s = SandboxProgramSnapshot.capture(c);
  c.dispose();
  return s;
}

List<String> _unitaryOps(CircuitProgram p) => [
      for (final op in p.operations)
        if (op is UnitaryOperation) '${op.gate.type.name}@q${op.target}',
    ];

Future<void> _pump(WidgetTester tester, Widget composer) async {
  tester.view.physicalSize = const Size(411, 914);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: composer));
  await tester.pumpAndSettle();
  if (find.text('Start Composing').evaluate().isNotEmpty) {
    await tester.tap(find.text('Start Composing'));
    await tester.pumpAndSettle();
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the native host does not offer measurement placement', () {
    expect(ComposerHostCapabilities.nativeComposer.executesMeasurements,
        isFalse);
    expect(
        ComposerHostCapabilities.nativeComposer.exposesMeasurementPlacement,
        isFalse);
  });

  for (final ownership in ComposerSessionOwnership.values) {
    testWidgets('no measurement tile in the native ${ownership.name} Composer',
        (tester) async {
      await _pump(
        tester,
        QuantumComposer(
          levelId: -1,
          level: createSandboxComposerLevel(2),
          onLevelUnlocked: null,
          sessionOwnership: ownership,
          sandboxPersistenceStore:
              SandboxPersistenceStore(storage: FaultStorage()),
        ),
      );
      expect(find.byKey(_measurementTile), findsNothing);
      expect(find.text('M'), findsNothing);
    });
  }

  testWidgets('a host that can run measurements still offers placement',
      (tester) async {
    await _pump(
      tester,
      QuantumComposer(
        levelId: -1,
        level: createSandboxComposerLevel(2),
        onLevelUnlocked: null,
        sessionOwnership: ComposerSessionOwnership.sandbox,
        sandboxPersistenceStore:
            SandboxPersistenceStore(storage: FaultStorage()),
        capabilities:
            const ComposerHostCapabilities(executesMeasurements: true),
      ),
    );
    expect(find.byKey(_measurementTile), findsOneWidget);
  });

  group('a saved measured Sandbox circuit', () {
    Future<(FaultStorage, SandboxPersistenceStore)> open(
        WidgetTester tester) async {
      final storage = FaultStorage();
      final store = SandboxPersistenceStore(storage: storage);
      final program = _measuredProgram();
      await SandboxWorkspacePersistence(storage).queue(2).saveProgram(program);
      await _pump(
        tester,
        QuantumComposer(
          levelId: -1,
          level: createSandboxComposerLevel(2),
          onLevelUnlocked: null,
          sessionOwnership: ComposerSessionOwnership.sandbox,
          initialSandboxProgram: program,
          sandboxPersistenceStore: store,
        ),
      );
      return (storage, store);
    }

    testWidgets('is explained, never simulated, and kept until the learner '
        'acts', (tester) async {
      final (storage, _) = await open(tester);
      expect(find.byKey(const ValueKey('native-measured-circuit-notice')),
          findsOneWidget);
      expect(find.byType(UnexecutedMeasuredCircuit), findsWidgets);
      // No state panel: the initial state is never shown as a result.
      expect(find.byType(StateVectorDisplay), findsNothing);
      expect(find.textContaining('contains a measurement'), findsOneWidget);
      // Cancelling the confirmation keeps everything.
      await tester.tap(find.byKey(const ValueKey('native-remove-measurements')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('native-measured-circuit-notice')),
          findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      final saved = (await SandboxWorkspacePersistence(storage).load(2))!;
      expect(saved.program.isUnitary, isFalse);
      expect(saved.program.operations.whereType<MeasureZOperation>(),
          hasLength(1));
    });

    testWidgets('removing measurements keeps every gate, in order, and '
        'persists', (tester) async {
      final (storage, _) = await open(tester);
      final before = _unitaryOps(_measuredProgram().program);
      await tester.tap(find.byKey(const ValueKey('native-remove-measurements')));
      await tester.pumpAndSettle();
      expect(find.text('Remove measurements?'), findsOneWidget);
      await tester.tap(find.text('Remove measurements').last);
      await tester.pumpAndSettle();
      expect(find.byType(UnexecutedMeasuredCircuit), findsNothing);
      expect(find.byType(StateVectorDisplay), findsWidgets);
      // Restart: the saved Sandbox reopens as the same gates, unitary.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      final saved = (await SandboxWorkspacePersistence(storage).load(2))!;
      expect(saved.program.isUnitary, isTrue);
      expect(_unitaryOps(saved.program), before);
      final restored = saved.restoreCircuit()..runSimulation();
      // (Z·X)|0⟩ on q1 = −|1⟩, H|0⟩ on q0: −(|10⟩ + |11⟩)/√2.
      final amplitudes = restored.currentState.stateVector;
      expect(amplitudes[2].real, closeTo(-0.7071067811865476, 1e-9));
      expect(amplitudes[3].real, closeTo(-0.7071067811865476, 1e-9));
      expect(amplitudes[0].real, closeTo(0, 1e-9));
    });
  });
}

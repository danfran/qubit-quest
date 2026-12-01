// v2.6 M12B: explicit educational constraints (M12A-D05) and the
// explanation of an operator-check failure whose displayed input already
// matches (M12A-D10). Shared by web (ExerciseCheckFeedback) and native
// (QuantumComposer Check Result).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/campaign_progress.dart';
import 'package:quantumquiz/models/composer_check_feedback.dart';
import 'package:quantumquiz/models/mastery_2_catalogue.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/qq_levels.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/screens/web_exercise_workspace.dart';
import 'package:shared_preferences/shared_preferences.dart';

ComposerLevel _lesson(int id) => getJourneyLessonById(id)! as ComposerLevel;

QuantumCircuit _withX(ComposerLevel level, int count) {
  final c = QuantumCircuit(currentLevel: level);
  for (var i = 0; i < count; i++) {
    c.insertSingleGateWithOutcome(
        Gate.fromIdentifier(SelectedGateType.x), c.maxCircuitDepth(), 0);
  }
  c.runSimulation();
  return c;
}

void main() {
  group('Lesson 3 "Different Paths" requires more than one gate', () {
    final level = _lesson(3);

    test('the constraint is declared on Lesson 3 only', () {
      expect(level.minimumLearnerGates, 2);
      for (var i = 1; i <= ProgressionRules.guidedDiscoveryLevelCount; i++) {
        final l = getJourneyLessonById(i);
        if (i != 3 && l is ComposerLevel) {
          expect(l.minimumLearnerGates, isNull, reason: 'J$i');
        }
      }
      for (final d in mastery2Catalogue.orderedDefinitions) {
        final l = d.levelDefinition;
        if (l is ComposerLevel) {
          expect(l.minimumLearnerGates, isNull, reason: d.semanticId);
        }
      }
    });

    for (final (count, success, stateMatches) in const [
      (0, false, false), // empty: still |0⟩
      (1, false, true), // reaches |1⟩ with one gate: rejected (D05)
      (2, false, false), // two X cancel: |0⟩
      (3, true, true),
      (4, false, false),
      (5, true, true),
    ]) {
      test('$count X gate(s): success $success', () {
        final result = level.evaluateCircuit(_withX(level, count));
        expect(result.success, success);
        expect(result.stateMatches, stateMatches);
        if (count == 1) {
          expect(result.explicitConstraint,
              ComposerLevel.minimumLearnerGatesConstraint);
          expect(result.explicitConstraintMatches, isFalse);
          final message = composerCheckFailureMessage(level, result);
          expect(message, contains('more than one gate'));
          expect(ExerciseCheckFeedback.failure(level, result).message,
              message);
        } else if (!success) {
          // A wrong state is still reported as a wrong state.
          expect(result.explicitConstraint, isNot(
              ComposerLevel.minimumLearnerGatesConstraint));
        }
      });
    }

    test('success text describes any accepted route', () {
      expect(level.discoveryText, isNot(contains('Three X gates')));
      expect(level.solutionExplanation, contains('odd number of X gates'));
    });
  });

  test('fixed activity gates do not count toward the minimum', () {
    final level = ComposerLevel(
      taskDescription: 'Fixture: add more than one gate.',
      numQubits: 1,
      initialQubitsStateStr: '0',
      initialQubitsState: ComposerLevel.getZeroStateVector(1),
      availableGates: [Gate.fromIdentifier(SelectedGateType.x)],
      solutionFinalVector: [
        for (final a in ComposerLevel.getZeroStateVector(1)) [a]
      ],
      minimumLearnerGates: 2,
      preInsertedGates: (c) => c.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.x), 0, 0,
          isDeletable: false),
    );
    // The constructor inserts the fixed X.
    final c = QuantumCircuit(currentLevel: level);
    expect(c.logicalGates.single.isDeletable, isFalse);
    c.insertSingleGateWithOutcome(
        Gate.fromIdentifier(SelectedGateType.x), c.maxCircuitDepth(), 0);
    c.runSimulation();
    expect(ComposerLevel.learnerGateCount(c), 1);
    expect(level.evaluateCircuit(c).success, isFalse);
    // Two more learner gates (X X) keep |0⟩ and meet the minimum.
    for (var i = 0; i < 2; i++) {
      c.insertSingleGateWithOutcome(
          Gate.fromIdentifier(SelectedGateType.x), c.maxCircuitDepth(), 0);
    }
    c.runSimulation();
    expect(ComposerLevel.learnerGateCount(c), 3);
    expect(level.evaluateCircuit(c).success, isTrue);
  });

  test('an earned Lesson 3 completion is kept', () async {
    final controller = CampaignProgressController(
      store: InMemoryCampaignProgressStore(CampaignProgressState(
          maxUnlockedLevel: 4, completedLessonIds: const {1, 2, 3})),
    );
    await controller.load();
    expect(controller.state.completedLessonIds, contains(3));
    expect(controller.state.maxUnlockedLevel, 4);
  });

  group('operator checks explain a matching displayed input (D10)', () {
    test('Mastery 45: X(q3) matches the displayed input only', () {
      final level = mastery2Catalogue.orderedDefinitions
          .singleWhere((d) => d.semanticId == 'every_control_matters')
          .levelDefinition as ComposerLevel;
      final c = QuantumCircuit(currentLevel: level)
        ..insertSingleGateWithOutcome(
            Gate.fromIdentifier(SelectedGateType.x), 0, 3)
        ..runSimulation();
      final result = level.evaluateCircuit(c);
      expect(result.stateMatches, isTrue);
      expect(result.success, isFalse);
      final message = composerCheckFailureMessage(level, result);
      expect(message, contains('The displayed input produces the correct '
          'result, but your circuit does not implement the required '
          'transformation for every input'));
    });

    test('a non-matching operator keeps the general explanation', () {
      final level = _lesson(68);
      final c = QuantumCircuit(currentLevel: level)..runSimulation();
      final result = level.evaluateCircuit(c);
      expect(result.stateMatches, isFalse);
      expect(composerCheckFailureMessage(level, result),
          contains('acts differently on at least one input'));
    });

    test('exact-state and global-phase explanations are unchanged', () {
      final level = _lesson(3);
      final result = level.evaluateCircuit(_withX(level, 2));
      expect(composerCheckFailureMessage(level, result),
          contains('does not match the target'));
    });
  });

  group('native Check Result', () {
    Future<List<int>> pumpLesson3(WidgetTester tester, int xGates) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(411, 914);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final unlocked = <int>[];
      final base = _lesson(3);
      final level = ComposerLevel(
        taskDescription: base.taskDescription,
        numQubits: 1,
        initialQubitsStateStr: '0',
        initialQubitsState: base.initialQubitsState,
        availableGates: base.availableGates,
        solutionFinalVector: base.solutionFinalVector,
        minimumLearnerGates: base.minimumLearnerGates,
        preInsertedGates: (c) {
          for (var i = 0; i < xGates; i++) {
            c.insertSinglePlacedGateAt(
                Gate.fromIdentifier(SelectedGateType.x), i, 0);
          }
        },
      );
      await tester.pumpWidget(MaterialApp(
        home: QuantumComposer(
          activityDomain: NumericActivityDomain.journey,
          levelId: 3,
          level: level,
          onLevelUnlocked: unlocked.add,
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check Result').first);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      return unlocked;
    }

    testWidgets('one X is rejected with the constraint explained',
        (tester) async {
      final unlocked = await pumpLesson3(tester, 1);
      expect(unlocked, isEmpty);
      expect(find.textContaining('more than one gate'), findsOneWidget);
    });

    testWidgets('three X complete the lesson', (tester) async {
      final unlocked = await pumpLesson3(tester, 3);
      expect(unlocked, [4]);
    });
  });
}

// v2.6 M12B (M12A-D08): the semantics tree names locked lessons, fixed and
// placed gates (with their wires) and the mathematics of a goal.
//
// This verifies the semantics tree only; it is not a TalkBack walkthrough.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quantumquiz/models/campaign_progress.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/qq_levels.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/home_page.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/utils/math_speech.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/mastery_math_test_platform.dart';

Future<void> _phone(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(411, 914);
  addTearDown(tester.view.reset);
}

void main() {
  useMasteryMathTestPlatform();
  setUpAll(() {
    PackageInfo.setMockInitialValues(
      appName: 'Qubit Quest',
      packageName: 'com.example.qubitquest',
      version: '2.6.0',
      buildNumber: '37',
      buildSignature: '',
    );
  });

  testWidgets('locked Journey lessons are named', (tester) async {
    await _phone(tester);
    final handle = tester.ensureSemantics();
    final controller = CampaignProgressController(
      store: InMemoryCampaignProgressStore(CampaignProgressState(
          maxUnlockedLevel: 2, completedLessonIds: const {1})),
    );
    await controller.load();
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: HomePage(progressController: controller),
    ));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey('home-action-Continue Journey')));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Lesson 3, locked'), findsOneWidget);
    expect(find.bySemanticsLabel('Lesson 2, locked'), findsNothing);
    handle.dispose();
  });

  Future<QuantumCircuit> pumpComposer(
      WidgetTester tester, ComposerLevel level) async {
    SharedPreferences.setMockInitialValues({});
    await _phone(tester);
    QuantumCircuit? model;
    final wrapped = ComposerLevel(
      taskDescription: level.taskDescription,
      numQubits: level.numQubits,
      initialQubitsStateStr: level.initialQubitsStateStr,
      initialQubitsState: level.initialQubitsState,
      availableGates: level.availableGates,
      solutionFinalVector: level.solutionFinalVector,
      preInsertedGates: (c) {
        model ??= c;
        level.preInsertGates(c);
      },
    );
    await tester.pumpWidget(MaterialApp(
      home: QuantumComposer(
        activityDomain: NumericActivityDomain.journey,
        levelId: 9001,
        level: wrapped,
        onLevelUnlocked: null,
      ),
    ));
    await tester.pumpAndSettle();
    return model!;
  }

  testWidgets('a goal with formulas is announced in words', (tester) async {
    final handle = tester.ensureSemantics();
    final lesson1 = getJourneyLessonById(1)! as ComposerLevel;
    expect(containsDelimitedMath(lesson1.taskDescription), isTrue);
    await pumpComposer(tester, lesson1);
    final spoken = mixedTextSpeech(lesson1.taskDescription);
    expect(spoken, contains('ket'));
    expect(find.bySemanticsLabel(spoken), findsWidgets);
    handle.dispose();
  });

  testWidgets('fixed and placed gates name their gate and wires',
      (tester) async {
    final handle = tester.ensureSemantics();
    final model = await pumpComposer(
      tester,
      ComposerLevel(
        taskDescription: 'Semantics fixture',
        numQubits: 3,
        initialQubitsStateStr: '000',
        initialQubitsState: ComposerLevel.getZeroStateVector(3),
        availableGates: [Gate.fromIdentifier(SelectedGateType.x)],
        solutionFinalVector: [
          for (final a in ComposerLevel.getZeroStateVector(3)) [a]
        ],
        preInsertedGates: (c) {
          c.insertSinglePlacedGateAt(
              Gate.fromIdentifier(SelectedGateType.hadamard), 0, 1,
              isDeletable: false);
          c.insertDoublePlacedGateAt(
              Gate.fromIdentifier(SelectedGateType.cnot), 1, 2, 0);
        },
      ),
    );
    expect(model.logicalGates, hasLength(2));
    final fixed = tester.getSemantics(find.bySemanticsLabel('Fixed gate H'));
    expect(fixed.value, 'on q1, step 1');
    final cx = model.logicalGates
        .singleWhere((g) => g.type == SelectedGateType.cnot);
    final placed = tester
        .getSemantics(find.bySemanticsLabel('Gate ${cx.gate.label}'));
    expect(placed.value, 'control q0, target q2, step 2');
    handle.dispose();
  });
}

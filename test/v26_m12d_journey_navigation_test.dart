// v2.6 M12D: system Back on a chapter introduction returns to the Journey
// instead of moving forward (M12C-N08), and the Learning Journey Complete
// acknowledgement appears exactly once, after the completion that finishes
// the Journey (M12C-N10).
//
// The lesson is completed through the real flow: catalogue tile, mystery
// card, a gate dragged from the palette, Check Result and the Discovery
// card. Progress before the final completion is seeded (documented).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quantumquiz/models/campaign_progress.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/qq_levels.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/home_page.dart';
import 'package:quantumquiz/screens/learning_flow_widgets.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/widgets/circuit_layout_metrics.dart';
import 'package:quantumquiz/widgets/journey_complete_acknowledgement.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/mastery_math_test_platform.dart';

const _chapter1IntroKey =
    'chapter_intro_seen_chapter_1_information_vertical_slice';

Future<CampaignProgressController> _home(
    WidgetTester tester, CampaignProgressState state) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(411, 914);
  addTearDown(tester.view.reset);
  final controller =
      CampaignProgressController(store: InMemoryCampaignProgressStore(state));
  await controller.load();
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData.dark(useMaterial3: true),
    home: HomePage(progressController: controller),
  ));
  await tester.pumpAndSettle();
  return controller;
}

Future<void> _openJourney(WidgetTester tester) async {
  final journey = find.byKey(const ValueKey('home-action-Continue Journey'));
  final review = find.byKey(const ValueKey('home-action-Learning Journey'));
  await tester.tap(journey.evaluate().isNotEmpty ? journey : review);
  await tester.pumpAndSettle();
}

Future<void> _tapLesson(WidgetTester tester, int id) async {
  final tile = find.byKey(ValueKey('journey-lesson-$id'));
  await tester.ensureVisible(tile);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Lesson 1 through the real UI: Experiment, X dragged onto q0, Check.
Future<void> _solveLesson1(WidgetTester tester) async {
  if (find.text('Begin Discovery').evaluate().isNotEmpty) {
    await tester.tap(find.text('Begin Discovery'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Experiment'));
  await tester.pumpAndSettle();
  if (find.text('Got it').evaluate().isNotEmpty) {
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
  }
  final box = tester.renderObject<RenderBox>(find
      .descendant(
          of: find.byKey(const ValueKey('circuit-interaction-surface')),
          matching: find.byType(GestureDetector))
      .first);
  final slot = box.localToGlobal(Offset(
      CircuitLayoutMetrics.padding + CircuitLayoutMetrics.gateSpacing / 2,
      CircuitLayoutMetrics.wireCenterY(0)));
  final tile =
      find.byKey(ValueKey('palette-gate-drag-${SelectedGateType.x.name}'));
  final gesture = await tester.startGesture(tester.getCenter(tile));
  for (var i = 1; i <= 6; i++) {
    await gesture.moveTo(Offset.lerp(tester.getCenter(tile), slot, i / 6)!);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await tester.pumpAndSettle();
  await tester.tap(find.text('Check Result').first);
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
  expect(find.text('Discovery Complete'), findsOneWidget);
}

/// Every Journey lesson complete except [missing] (completing a lesson
/// through the policy also completes all earlier ones, so a gap is seeded
/// directly, as older progress records can contain).
CampaignProgressState _allBut(int missing) => CampaignProgressPolicy.normalize(
      CampaignProgressState(
        maxUnlockedLevel: ProgressionRules.guidedDiscoveryLevelCount + 1,
        completedLessonIds: {
          for (var id = 1;
              id <= ProgressionRules.guidedDiscoveryLevelCount;
              id++)
            if (id != missing) id,
        },
      ),
    );

void main() {
  useMasteryMathTestPlatform();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() => PackageInfo.setMockInitialValues(
        appName: 'Qubit Quest',
        packageName: 'com.example.qubitquest',
        version: '2.6.0',
        buildNumber: '37',
        buildSignature: '',
      ));

  group('chapter introduction Back (N08)', () {
    testWidgets('Back returns to the Journey; nothing advances',
        (tester) async {
      final controller = await _home(tester, CampaignProgressState.fresh());
      final before = controller.state;
      await _openJourney(tester);
      await _tapLesson(tester, 1);
      expect(find.byType(ChapterIntroScreen), findsOneWidget);

      await _systemBack(tester);
      expect(find.byType(ChapterIntroScreen), findsNothing);
      expect(find.byType(MysteryPanel), findsNothing,
          reason: 'Back must not act as Begin Discovery');
      expect(find.byType(QuantumComposer), findsNothing);
      expect(
          find.byKey(const ValueKey('learning-journey-page')), findsOneWidget);
      expect(controller.state.completedLessonIds, before.completedLessonIds);
      expect(controller.state.maxUnlockedLevel, before.maxUnlockedLevel);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(_chapter1IntroKey), isNot(true),
          reason: 'an intro left with Back is offered again');

      // Reopening offers the intro again; Begin Discovery moves forward.
      await _tapLesson(tester, 1);
      expect(find.byType(ChapterIntroScreen), findsOneWidget);
      await tester.tap(find.text('Begin Discovery'));
      await tester.pumpAndSettle();
      expect(find.byType(MysteryPanel), findsOneWidget);
      expect(prefs.getBool(_chapter1IntroKey), isTrue);

      // Once begun, the intro is not repeated.
      await _systemBack(tester);
      await _tapLesson(tester, 1);
      expect(find.byType(ChapterIntroScreen), findsNothing);
      expect(find.byType(MysteryPanel), findsOneWidget);
    });

    testWidgets('a learner who already saw the intro goes straight on',
        (tester) async {
      SharedPreferences.setMockInitialValues({_chapter1IntroKey: true});
      await _home(tester, CampaignProgressState.fresh());
      await _openJourney(tester);
      await _tapLesson(tester, 1);
      expect(find.byType(ChapterIntroScreen), findsNothing);
      expect(find.byType(MysteryPanel), findsOneWidget);
    });
  });

  group('Learning Journey Complete (N10)', () {
    test('totals come from the curriculum', () {
      final totals = journeyCurriculumTotals();
      expect(totals.chapters, journeyChapters.length);
      expect(totals.lessons, ProgressionRules.guidedDiscoveryLevelCount);
    });

    test('only the completion that finishes the Journey qualifies', () {
      final almost = _allBut(71);
      final done = CampaignProgressPolicy.completeLesson(almost, 71);
      expect(CampaignProgressPolicy.completionFinishesJourney(almost, done),
          isTrue);
      // Reviewing a lesson when everything is already complete.
      expect(
          CampaignProgressPolicy.completionFinishesJourney(
              done, CampaignProgressPolicy.completeLesson(done, 71)),
          isFalse);
      // A completion that leaves another lesson open.
      final gap = _allBut(5);
      final stillGap = CampaignProgressPolicy.completeLesson(
          CampaignProgressState.fresh(), 1);
      expect(
          CampaignProgressPolicy.completionFinishesJourney(
              CampaignProgressState.fresh(), stillGap),
          isFalse);
      expect(CampaignProgressPolicy.isJourneyComplete(gap), isFalse);
    });

    testWidgets(
        'finishing the Journey shows it once, after the Discovery card; '
        'Back returns to the Journey', (tester) async {
      SharedPreferences.setMockInitialValues({_chapter1IntroKey: true});
      // Seeded: every lesson except Lesson 1 (the last one left).
      final controller = await _home(tester, _allBut(1));
      await _openJourney(tester);
      await _tapLesson(tester, 1);
      await _solveLesson1(tester);
      expect(find.byType(JourneyCompleteDialog), findsNothing,
          reason: 'the Discovery card comes first');
      await tester.tap(find.text('Continue Journey'));
      await tester.pumpAndSettle();

      expect(find.byType(JourneyCompleteDialog), findsOneWidget);
      expect(find.text('Learning Journey Complete'), findsOneWidget);
      expect(
          tester
              .widget<Text>(
                  find.byKey(const ValueKey('journey-complete-totals')))
              .data,
          'You have completed all ${journeyChapters.length} chapters and '
          '${ProgressionRules.guidedDiscoveryLevelCount} lessons of the '
          'Qubit Quest Learning Journey.');
      expect(find.byType(ChapterCompleteScreen), findsNothing);
      expect(
          CampaignProgressPolicy.isJourneyComplete(controller.state), isTrue);

      await _systemBack(tester);
      expect(find.byType(JourneyCompleteDialog), findsNothing);
      expect(find.byType(MysteryPanel), findsNothing,
          reason: 'no further lesson opens');
      expect(
          find.byKey(const ValueKey('learning-journey-page')), findsOneWidget);

      // Reviewing a completed lesson does not show it again.
      await _tapLesson(tester, 1);
      await _solveLesson1(tester);
      await tester.tap(find.text('Continue Journey'));
      await tester.pumpAndSettle();
      expect(find.byType(JourneyCompleteDialog), findsNothing);
    });

    for (final (key, expectation) in <(String, Finder)>[
      (
        'journey-complete-mastery',
        find.byKey(const ValueKey('mastery-challenges-page'))
      ),
      ('journey-complete-notebook', find.byType(DiscoveriesScreen)),
      ('journey-complete-composer', find.text('Choose Number of Qubits')),
    ]) {
      testWidgets('destination $key opens', (tester) async {
        SharedPreferences.setMockInitialValues({_chapter1IntroKey: true});
        await _home(tester, _allBut(1));
        await _openJourney(tester);
        await _tapLesson(tester, 1);
        await _solveLesson1(tester);
        await tester.tap(find.text('Continue Journey'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        expect(find.byType(JourneyCompleteDialog), findsNothing);
        expect(expectation, findsWidgets);
      });
    }

    testWidgets('an existing completed learner is not shown it on launch',
        (tester) async {
      await _home(tester, CampaignProgressPolicy.completeLesson(_allBut(1), 1));
      expect(find.byType(JourneyCompleteDialog), findsNothing);
      await _openJourney(tester);
      expect(find.byType(JourneyCompleteDialog), findsNothing);
    });
  });
}

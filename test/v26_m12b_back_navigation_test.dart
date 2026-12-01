// v2.6 M12B (M12A-D17): system Back on the lesson mystery card and on the
// Discovery card leaves the lesson flow instead of moving forward.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quantumquiz/models/campaign_progress.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/home_page.dart';
import 'package:quantumquiz/screens/learning_flow_widgets.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/widgets/circuit_layout_metrics.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/mastery_math_test_platform.dart';

Future<CampaignProgressController> _home(
    WidgetTester tester, CampaignProgressState state) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(411, 914);
  addTearDown(tester.view.reset);
  final controller = CampaignProgressController(
      store: InMemoryCampaignProgressStore(state));
  await controller.load();
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData.dark(useMaterial3: true),
    home: HomePage(progressController: controller),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('home-action-Continue Journey')));
  await tester.pumpAndSettle();
  return controller;
}

/// Opens a lesson and passes the one-time chapter intro, if shown.
Future<void> _openLesson(WidgetTester tester, int id) async {
  final tile = find.byKey(ValueKey('journey-lesson-$id'));
  await tester.ensureVisible(tile);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
  if (find.text('Begin Discovery').evaluate().isNotEmpty) {
    await tester.tap(find.text('Begin Discovery'));
    await tester.pumpAndSettle();
  }
}

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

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

  testWidgets('Back on the mystery card returns to the Journey',
      (tester) async {
    final controller = await _home(
        tester,
        CampaignProgressPolicy.completeLesson(
            CampaignProgressState.fresh(), 1));
    final before = controller.state;
    await _openLesson(tester, 2);
    expect(find.byType(MysteryPanel), findsOneWidget);
    await _systemBack(tester);
    expect(find.byType(MysteryPanel), findsNothing);
    expect(find.byType(QuantumComposer), findsNothing);
    expect(find.byKey(const ValueKey('learning-journey-page')), findsOneWidget);
    expect(controller.state.completedLessonIds, before.completedLessonIds);
    expect(controller.state.maxUnlockedLevel, before.maxUnlockedLevel);
  });

  testWidgets('"Experiment" still opens the lesson', (tester) async {
    await _home(
        tester,
        CampaignProgressPolicy.completeLesson(
            CampaignProgressState.fresh(), 1));
    await _openLesson(tester, 2);
    await tester.tap(find.text('Experiment'));
    await tester.pumpAndSettle();
    expect(find.byType(QuantumComposer), findsOneWidget);
  });

  testWidgets('Back on the Discovery card keeps the completion and does not '
      'open the next lesson', (tester) async {
    final controller = await _home(tester, CampaignProgressState.fresh());
    await _openLesson(tester, 1);
    await tester.tap(find.text('Experiment'));
    await tester.pumpAndSettle();
    if (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
    }
    // Lesson 1: drag X onto q0, then Check Result.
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
    await _systemBack(tester);
    expect(find.text('Discovery Complete'), findsNothing);
    expect(find.byType(MysteryPanel), findsNothing,
        reason: 'Back must not open Lesson 2');
    expect(find.byKey(const ValueKey('learning-journey-page')), findsOneWidget);
    expect(controller.state.completedLessonIds, contains(1));
  });
}

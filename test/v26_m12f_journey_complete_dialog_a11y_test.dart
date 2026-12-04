// v2.6 M12F (M12E-F01): the Learning Journey Complete acknowledgement must be
// fully operable without a pointer: every destination is an actionable
// semantic control, keyboard focus starts and stays inside the modal,
// Tab / Shift+Tab reach every control, and Enter / Space activate it.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/widgets/journey_complete_acknowledgement.dart';
import 'package:quantumquiz/widgets/qq_scientific_primitives.dart';
import 'package:quantumquiz/widgets/qubit_quest_workspace_primitives.dart';

const _destinationKeys = {
  JourneyCompleteDestination.mastery: ValueKey('journey-complete-mastery'),
  JourneyCompleteDestination.notebook: ValueKey('journey-complete-notebook'),
  JourneyCompleteDestination.composer: ValueKey('journey-complete-composer'),
};

class _Host extends StatefulWidget {
  const _Host({required this.onResult, required this.onBackground});
  final ValueChanged<JourneyCompleteDestination?> onResult;
  final VoidCallback onBackground;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  final openerFocus = FocusNode(debugLabel: 'opener');

  @override
  void dispose() {
    openerFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          TextButton(
            key: const ValueKey('background-before'),
            onPressed: widget.onBackground,
            child: const Text('Background before'),
          ),
          TextButton(
            key: const ValueKey('opener'),
            focusNode: openerFocus,
            onPressed: () async => widget
                .onResult(await showJourneyCompleteAcknowledgement(context)),
            child: const Text('Open'),
          ),
          TextButton(
            key: const ValueKey('background-after'),
            onPressed: widget.onBackground,
            child: const Text('Background after'),
          ),
        ]),
      );
}

Future<({List<JourneyCompleteDestination?> results, List<int> background})>
    _open(WidgetTester tester) async {
  final results = <JourneyCompleteDestination?>[];
  final background = <int>[];
  await tester.binding.setSurfaceSize(const Size(900, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(
    home: _Host(
      onResult: results.add,
      onBackground: () => background.add(1),
    ),
  ));
  // Open with the keyboard, as a keyboard user would.
  final state = tester.state<_HostState>(find.byType(_Host));
  state.openerFocus.requestFocus();
  await tester.pump();
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pumpAndSettle();
  expect(find.byType(JourneyCompleteDialog), findsOneWidget);
  return (results: results, background: background);
}

bool _focusInsideDialog() {
  final ctx = FocusManager.instance.primaryFocus?.context;
  if (ctx == null) return false;
  return ctx.findAncestorWidgetOfExactType<JourneyCompleteDialog>() != null;
}

String? _focusedKey() {
  final ctx = FocusManager.instance.primaryFocus?.context;
  if (ctx == null) return null;
  String? key;
  ctx.visitAncestorElements((e) {
    final k = e.widget.key;
    if (k is ValueKey<String> && k.value.startsWith('journey-complete-')) {
      key = k.value;
      return false;
    }
    if (e.widget is TextButton) {
      final t = ((e.widget as TextButton).child as Text?)?.data;
      key = 'button:$t';
      return false;
    }
    return true;
  });
  return key;
}

void main() {
  testWidgets('each destination is an actionable semantic control',
      (tester) async {
    final handle = tester.ensureSemantics();
    final opened = await _open(tester);
    for (final entry in _destinationKeys.entries) {
      expect(
          tester.getSemantics(find.byKey(entry.value)),
          isSemantics(
              isButton: true, isFocusable: true, hasTapAction: true),
          reason: '${entry.key}');
      expect(tester.getSemantics(find.byKey(entry.value)).label, isNotEmpty);
    }
    // Semantic activation (what TalkBack / a web screen reader performs).
    final node = tester.getSemantics(
        find.byKey(_destinationKeys[JourneyCompleteDestination.notebook]!));
    node.owner!.performAction(node.id, SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(find.byType(JourneyCompleteDialog), findsNothing);
    expect(opened.results, [JourneyCompleteDestination.notebook]);
    handle.dispose();
  });

  testWidgets('initial focus is inside the modal and Tab never leaves it',
      (tester) async {
    await _open(tester);
    expect(_focusInsideDialog(), isTrue,
        reason: 'focus starts in the dialog, not on the opener behind it');
    // The safe default: Enter at once keeps the learner on the Journey.
    expect(_focusedKey(), 'button:Back to Journey');
    final seen = <String?>{};
    for (var i = 0; i < 12; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_focusInsideDialog(), isTrue, reason: 'Tab $i left the modal');
      seen.add(_focusedKey());
    }
    expect(
        seen,
        containsAll(<String>[
          'journey-complete-mastery',
          'journey-complete-notebook',
          'journey-complete-composer',
          'button:Back to Journey',
        ]));
    // Shift+Tab also stays inside.
    for (var i = 0; i < 6; i++) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(_focusInsideDialog(), isTrue,
          reason: 'Shift+Tab $i left the modal');
    }
  });

  for (final activator in [
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.space
  ]) {
    testWidgets('${activator.keyLabel} activates the focused destination',
        (tester) async {
      final opened = await _open(tester);
      for (var i = 0;
          i < 8 && _focusedKey() != 'journey-complete-composer';
          i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(_focusedKey(), 'journey-complete-composer');
      await tester.sendKeyEvent(activator);
      await tester.pumpAndSettle();
      expect(find.byType(JourneyCompleteDialog), findsNothing);
      expect(opened.results, [JourneyCompleteDestination.composer]);
      expect(opened.background, isEmpty);
    });
  }

  testWidgets('Back to Journey is unchanged and focus returns to the opener',
      (tester) async {
    final opened = await _open(tester);
    await tester.tap(find.text('Back to Journey'));
    await tester.pumpAndSettle();
    expect(opened.results, [JourneyCompleteDestination.journey]);
    final state = tester.state<_HostState>(find.byType(_Host));
    expect(state.openerFocus.hasPrimaryFocus, isTrue);
  });

  testWidgets('background controls cannot be activated while it is open',
      (tester) async {
    final opened = await _open(tester);
    // A pointer on the barrier does not reach the page behind.
    await tester.tap(find.text('Background after'), warnIfMissed: false);
    await tester.pump();
    expect(find.byType(JourneyCompleteDialog), findsOneWidget);
    // Keyboard traversal never focuses a background control, so Enter cannot
    // activate one while the modal is open.
    for (var i = 0; i < 10; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_focusedKey(), isNot(startsWith('button:Background')));
      expect(_focusedKey(), isNot('button:Open'));
    }
    expect(opened.background, isEmpty);
    expect(find.byType(JourneyCompleteDialog), findsOneWidget);
  });

  testWidgets('pointer activation of every destination still works',
      (tester) async {
    for (final entry in _destinationKeys.entries) {
      final opened = await _open(tester);
      await tester.ensureVisible(find.byKey(entry.value));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(entry.value));
      await tester.pumpAndSettle();
      expect(opened.results, [entry.key]);
    }
  });

  group('M12E-F01 audit: same pattern in shared controls', () {
    testWidgets('toggle chip semantic tap toggles it', (tester) async {
      final handle = tester.ensureSemantics();
      final values = <bool>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: QqToggleChip(
              label: 'Non-zero only', value: false, onChanged: values.add),
        ),
      ));
      final node = tester.getSemantics(find.byType(QqToggleChip));
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pump();
      expect(values, [true]);
      handle.dispose();
    });

    testWidgets('disclosure header semantic tap expands it', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: QqDisclosure(
            title: 'Mathematics',
            toggleKey: ValueKey('disclosure'),
            child: Text('Revealed body'),
          ),
        ),
      ));
      expect(find.text('Revealed body'), findsNothing);
      final node = tester.getSemantics(find.bySemanticsLabel('Mathematics'));
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pump();
      expect(find.text('Revealed body'), findsOneWidget);
      handle.dispose();
    });
  });
}

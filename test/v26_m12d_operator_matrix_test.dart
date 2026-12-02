// v2.6 M12D (M12C-N02): the native Overall Operator Matrix shows every
// entry of 1- to 5-qubit operators. At both scroll ends the first/last
// column and row and the opening/closing delimiters are on screen, clear of
// the scrollbars; the matrix box never needs the dialog's own scroll (the
// cause of the hidden last row in landscape); Close stays reachable.
//
// Reaching the last column is established with identifiable entries
// ("r,c"), not inferred from repetitive values, and also checked for the
// real 5-qubit operator from the M12C reproduction, opened from the
// Composer menu.
import 'dart:math' as math;

import 'package:advance_math/advance_math.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/sandbox_circuit_persistence.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/operator_matrix_dialog.dart';
import 'package:quantumquiz/screens/quantum_composer.dart';
import 'package:quantumquiz/utils/complex_formatter.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sizes = <(String, Size, double)>[
  ('phone portrait', Size(411, 914), 1.0),
  ('phone landscape', Size(914, 411), 1.0),
  ('tablet landscape', Size(1280, 800), 1.0),
  ('tablet portrait', Size(800, 1280), 1.0),
  ('small phone 1.3× text', Size(360, 640), 1.3),
  ('small landscape 1.3× text', Size(640, 360), 1.3),
];

List<List<String>> _identifiable(int n) => [
      for (var r = 0; r < n; r++) [for (var c = 0; c < n; c++) '$r,$c'],
    ];

Future<void> _setView(WidgetTester tester, Size size, double scale) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _open(
    WidgetTester tester, int qubits, List<List<String>> entries) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) =>
                  OperatorMatrixDialog(numQubits: qubits, entries: entries),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

ScrollPosition _position(WidgetTester tester, String key) => tester
    .state<ScrollableState>(find
        .descendant(
            of: find.byKey(ValueKey(key)), matching: find.byType(Scrollable))
        .first)
    .position;

Rect _viewport(WidgetTester tester) => tester
    .getRect(find.byKey(const ValueKey('operator-matrix-vertical-scroll')));

/// [finder] is fully inside the visible matrix box, clear of the scrollbar
/// strips along the right and bottom edges.
void _expectFullyVisible(WidgetTester tester, Finder finder, String what) {
  final view = _viewport(tester);
  final rect = tester.getRect(finder);
  const scrollbar = 6.0;
  expect(rect.left >= view.left - .5 && rect.top >= view.top - .5, isTrue,
      reason: '$what $rect starts outside $view');
  expect(rect.right <= view.right - scrollbar + .5, isTrue,
      reason: '$what $rect reaches under the vertical scrollbar of $view');
  expect(rect.bottom <= view.bottom - scrollbar + .5, isTrue,
      reason: '$what $rect reaches under the horizontal scrollbar of $view');
}

Future<void> _scrollTo(WidgetTester tester, {required bool end}) async {
  for (final key in const [
    'operator-matrix-horizontal-scroll',
    'operator-matrix-vertical-scroll',
  ]) {
    final p = _position(tester, key);
    p.jumpTo(end ? p.maxScrollExtent : p.minScrollExtent);
  }
  await tester.pumpAndSettle();
}

void main() {
  for (final (label, size, scale) in _sizes) {
    group(label, () {
      for (var qubits = 1; qubits <= 5; qubits++) {
        final n = 1 << qubits;
        testWidgets('$qubits qubit(s): all $n×$n entries reachable',
            (tester) async {
          await _setView(tester, size, scale);
          await _open(tester, qubits, _identifiable(n));
          expect(tester.takeException(), isNull);

          // Every entry is laid out (none dropped).
          expect(
              find.byKey(ValueKey('operator-matrix-entry-${n - 1}-${n - 1}')),
              findsOneWidget);
          expect(
              find.byWidgetPredicate((w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>)
                      .value
                      .startsWith('operator-matrix-entry-')),
              findsNWidgets(n * n));

          // No outer scroll around the matrix box (the cause of the hidden
          // last row in landscape): the caption has no scrolling ancestor,
          // and the box ends above Close.
          expect(
              find.ancestor(
                  of: find
                      .byKey(const ValueKey('operator-matrix-vertical-scroll')),
                  matching: find.byType(Scrollable)),
              findsNothing);
          expect(_viewport(tester).bottom,
              lessThanOrEqualTo(tester.getRect(find.text('Close')).top));

          // Start: first entry, first column/row labels, opening bracket.
          await _scrollTo(tester, end: false);
          _expectFullyVisible(tester,
              find.byKey(const ValueKey('operator-matrix-entry-0-0')), '0,0');
          _expectFullyVisible(
              tester,
              find.byKey(const ValueKey('operator-matrix-open-bracket')),
              'opening bracket');
          expect(find.text('0,0'), findsOneWidget);

          // End: last entry, last column label, closing bracket.
          await _scrollTo(tester, end: true);
          final last =
              find.byKey(ValueKey('operator-matrix-entry-${n - 1}-${n - 1}'));
          _expectFullyVisible(tester, last, 'last entry');
          final lastText = tester.widget<Text>(last).data;
          expect(lastText, '${n - 1},${n - 1}');
          final close =
              find.byKey(const ValueKey('operator-matrix-close-bracket'));
          final closeRect = tester.getRect(close);
          expect(closeRect.right <= _viewport(tester).right + .5, isTrue,
              reason: 'closing bracket beyond the box');
          expect(closeRect.left >= _viewport(tester).left, isTrue);
          // The last row's bracket curl ends below the last row label.
          final lastRow = tester
              .getRect(find.byKey(ValueKey('operator-matrix-row-${n - 1}')));
          expect(lastRow.bottom <= _viewport(tester).bottom - 6 + .5, isTrue,
              reason: 'last row hidden');

          // Right end, top: the last column's basis label.
          _position(tester, 'operator-matrix-vertical-scroll').jumpTo(0);
          await tester.pumpAndSettle();
          _expectFullyVisible(
              tester,
              find.byKey(ValueKey('operator-matrix-column-${n - 1}')),
              'last column label');

          // Close is on screen and dismisses.
          final closeButton = find.text('Close');
          final window = Offset.zero & size;
          expect(window.contains(tester.getCenter(closeButton)), isTrue);
          await tester.tap(closeButton);
          await tester.pumpAndSettle();
          expect(find.byType(OperatorMatrixDialog), findsNothing);
        });
      }
    });
  }

  testWidgets('the Composer menu opens the full 5-qubit operator',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _setView(tester, const Size(411, 914), 1);
    final level = createSandboxComposerLevel(5);
    final model = <QuantumCircuit>[];
    final configured = ComposerLevel(
      taskDescription: level.taskDescription,
      numQubits: 5,
      initialQubitsStateStr: '00000',
      initialQubitsState: ComposerLevel.getZeroStateVector(5),
      availableGates: level.availableGates,
      solutionFinalVector: const [],
      // The M12C reproduction: H on every qubit, T on q0, Z on q2.
      preInsertedGates: (c) {
        model.add(c);
        for (var q = 0; q < 5; q++) {
          c.insertSinglePlacedGateAt(
              Gate.fromIdentifier(SelectedGateType.hadamard), 0, q);
        }
        c.insertSinglePlacedGateAt(
            Gate.fromIdentifier(SelectedGateType.t), 1, 0);
        c.insertSinglePlacedGateAt(
            Gate.fromIdentifier(SelectedGateType.z), 1, 2);
      },
    );
    await tester.pumpWidget(MaterialApp(
      home: QuantumComposer(
        activityDomain: NumericActivityDomain.journey,
        levelId: -1,
        level: configured,
        onLevelUnlocked: null,
      ),
    ));
    await tester.pumpAndSettle();
    final intro = find.text('Start Composing');
    if (intro.evaluate().isNotEmpty) {
      await tester.tap(intro);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('composer-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Operator Matrix').last);
    await tester.pumpAndSettle();
    expect(find.byType(OperatorMatrixDialog), findsOneWidget);

    // Independently computed entries: U[r][c] = phase(r)·(−1)^{r·c}/√32,
    // phase = T on q0 (e^{iπ/4} when bit0 of r) and Z on q2 (−1 when bit2).
    final matrix = model.single.getOverallCircuitMatrix();
    for (final (r, c) in const [
      (0, 0),
      (31, 31),
      (5, 27),
      (27, 28),
      (31, 30)
    ]) {
      final sign = _parity(r & c) ? -1.0 : 1.0;
      var value = Complex(sign / math.sqrt(32), 0);
      if (r & 1 == 1) {
        value = value * Complex(1 / math.sqrt(2), 1 / math.sqrt(2));
      }
      if (r & 4 == 4) value = value * Complex(-1, 0);
      final actual = matrix.rows.elementAt(r).elementAt(c);
      expect(
          (actual.real - value.real).abs() < 1e-9 &&
              (actual.imaginary - value.imaginary).abs() < 1e-9,
          isTrue,
          reason: 'U[$r][$c]');
      final shown = tester
          .widget<Text>(find.byKey(ValueKey('operator-matrix-entry-$r-$c')))
          .data;
      expect(shown, formatComplex(actual).replaceAll('-', '−'));
    }
    await _scrollTo(tester, end: true);
    _expectFullyVisible(tester,
        find.byKey(const ValueKey('operator-matrix-entry-31-31')), 'U[31][31]');
    _position(tester, 'operator-matrix-vertical-scroll').jumpTo(0);
    await tester.pumpAndSettle();
    _expectFullyVisible(tester,
        find.byKey(const ValueKey('operator-matrix-column-31')), '|11111⟩');
    expect(
        tester
            .widget<Text>(
                find.byKey(const ValueKey('operator-matrix-column-31')))
            .data,
        '|11111⟩');
  });
}

bool _parity(int v) {
  var p = false;
  while (v != 0) {
    p = !p;
    v &= v - 1;
  }
  return p;
}

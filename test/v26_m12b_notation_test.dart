// v2.6 M12B (M12A-D12): notation and wording details.
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/canonical_composer_solution.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/screens/learning_flow_widgets.dart';
import 'package:quantumquiz/screens/learning_map_screen.dart';
import 'package:quantumquiz/widgets/bloch_explorer_panels.dart';
import 'package:quantumquiz/widgets/executable_notebook_example_view.dart';
import 'package:quantumquiz/widgets/latex_text.dart';
import 'package:quantumquiz/widgets/native_math_text.dart';

void main() {
  test('a sign opening a ket is typeset as unary', () {
    expect(LatexText.unaryKetSigns(r'|-i\rangle'), r'|{-}i\rangle');
    expect(LatexText.unaryKetSigns(r'|+\rangle'), r'|+\rangle');
    expect(LatexText.unaryKetSigns(r'(|0\rangle-i|1\rangle)/\sqrt{2}'),
        r'(|0\rangle-i|1\rangle)/\sqrt{2}',
        reason: 'a binary minus between terms is unchanged');
    expect(NativeMathText.plainText(r'|{-}i\rangle'), '|−i⟩');
  });

  test('Bloch gate angles have no unit coefficient', () {
    expect(BlochGatePanel.formatGateAngle(3.141592653589793 / 2), 'π/2');
    expect(BlochGatePanel.formatGateAngle(-3.141592653589793 / 2), '−π/2');
    expect(BlochGatePanel.formatGateAngle(3.141592653589793), 'π');
    expect(BlochGatePanel.formatGateAngle(-3.141592653589793), '−π');
    expect(BlochGatePanel.formatGateAngle(3 * 3.141592653589793 / 4), '3π/4');
    expect(BlochGatePanel.formatGateAngle(0), '0');
  });

  test('Notebook example steps use lowercase qubit names', () {
    expect(
        CompactCircuitPreview.stepLocation(
            const CanonicalCircuitStep.single(SelectedGateType.hadamard,
                targetQubit: 0)),
        'q0');
    expect(
        CompactCircuitPreview.stepLocation(
            const CanonicalCircuitStep.controlled(SelectedGateType.cy,
                controlQubit: 0, targetQubit: 1)),
        'q0 → q1');
    expect(
        CompactCircuitPreview.stepLocation(
            const CanonicalCircuitStep.multiControlledX(
                controlQubits: [0, 2, 4], targetQubit: 3)),
        'q0, q2, q4 → q3');
  });

  test('Notebook prose never breaks inside a ket', () {
    final kept = keepKetsTogether('between |00⟩ and |q1 q0⟩.');
    expect(kept, 'between |⁠00⟩ and |⁠q1 q0⟩.');
    expect(keepKetsTogether('no kets | here'), 'no kets | here');
  });

  test('Learning Map links show a typographic arrow', () {
    for (final link in LearningMapScreen.conceptLinks) {
      expect(link.displayLabel, isNot(contains('->')));
      expect(link.displayLabel, contains('→'));
    }
  });
}

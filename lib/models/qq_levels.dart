import 'dart:math' as math;
import 'package:quantumquiz/models/chapter_14_levels.dart';
import 'package:quantumquiz/models/chapter_13_levels.dart';

import 'package:advance_math/advance_math.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:quantumquiz/models/notebook_entries.dart';
import 'package:quantumquiz/models/canonical_composer_solution.dart';
import 'package:quantumquiz/models/canonical_solution_catalog.dart';
import 'package:quantumquiz/models/qq_levels_category.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/models/qq_level.dart';
import 'package:quantumquiz/models/sandbox_circuit_persistence.dart';

Complex get negOne => Complex(-1.0, 0.0); // -1
Complex get negI => Complex(0.0, -1.0); // -i

final List<List<Complex>> _ghzStarPlusTargetUnitary = [
  [
    Complex(math.sqrt1_2, 0),
    Complex(math.sqrt1_2, 0),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
  ],
  [
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex(math.sqrt1_2, 0),
    Complex(-math.sqrt1_2, 0),
  ],
  [
    Complex.zero(),
    Complex.zero(),
    Complex(math.sqrt1_2, 0),
    Complex(math.sqrt1_2, 0),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
  ],
  [
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex(math.sqrt1_2, 0),
    Complex(-math.sqrt1_2, 0),
    Complex.zero(),
    Complex.zero(),
  ],
  [
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex(math.sqrt1_2, 0),
    Complex(math.sqrt1_2, 0),
    Complex.zero(),
    Complex.zero(),
  ],
  [
    Complex.zero(),
    Complex.zero(),
    Complex(math.sqrt1_2, 0),
    Complex(-math.sqrt1_2, 0),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
  ],
  [
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex(math.sqrt1_2, 0),
    Complex(math.sqrt1_2, 0),
  ],
  [
    Complex(math.sqrt1_2, 0),
    Complex(-math.sqrt1_2, 0),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
    Complex.zero(),
  ],
];

final List<QQLevel> _authoredQQLevels = [
  // M1 — prediction and reversibility.
  CircuitReadingLevel(
    title: 'A Change That Cancels',
    taskDescription:
        r'The circuit starts in \( |0\rangle \) and applies the same bit-changing operation twice. What physical state leaves the circuit?',
    conceptIntro:
        'Quantum operations are reversible. Instead of choosing a gate, trace the displayed circuit from left to right and decide whether its changes survive.',
    numQubits: 1,
    initialQubitsStateString: '0',
    circuit: (circuit) {
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.x),
        0,
        0,
        isDeletable: false,
      );
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.x),
        1,
        0,
        isDeletable: false,
      );
    },
    options: const [
      r'\( |0\rangle \)',
      r'\( |1\rangle \)',
      r'\( |+\rangle = (|0\rangle+|1\rangle)/\sqrt{2} \)',
      r'\( |-\rangle = (|0\rangle-|1\rangle)/\sqrt{2} \)',
    ],
    correctOptionIndex: 0,
    hints: const [
      'Track the state after each operation rather than judging either gate in isolation.',
      'The first operation swaps the basis state. What does the same swap do a second time?',
    ],
    solutionExplanation:
        'X sends |0⟩ to |1⟩, and the second X sends |1⟩ back to |0⟩. Thus X² = I: the circuit contains real reversible actions whose combined effect cancels.',
  ),
  // M2 — operator action versus physical-state representation.
  McqLevel(
    title: 'Different Vectors, Same Qubit',
    taskDescription:
        r'After valid gate operations, three calculations display \( |1\rangle \), \( -|1\rangle \), and \( i|1\rangle \). Which interpretation is physically correct?',
    conceptIntro:
        'A gate can change the mathematical state vector without changing the physical quantum state, when the only difference is a single global phase multiplying every amplitude.',
    options: const [
      'They are three physically distinguishable pure states because their vectors are different.',
      'They represent the same physical pure state; the different global factors still record genuine operator actions.',
      'Only |1⟩ and −|1⟩ are equivalent; an imaginary global factor changes later measurements.',
      'They are equivalent only when measured immediately, but later gates can reveal which global factor was present.',
    ],
    correctOptionIndex: 1,
    hints: const [
      'Ask whether the factor changes one amplitude relative to another, or multiplies the entire state.',
      'Every possible prediction is unchanged when a whole pure-state vector is multiplied by a unit-magnitude complex number.',
    ],
    solutionExplanation:
        '|1⟩, −|1⟩, and i|1⟩ are different vector representatives of the same physical pure state. Z and Y still perform definite unitary actions; quantum physics simply identifies vectors that differ only by a global phase.',
  ),
  // M3 — Y on superposition exposes a relative sign.
  CircuitReadingLevel(
    title: 'Trace the Complex Flip',
    taskDescription:
        r'The circuit prepares an equal superposition and then applies Y. Ignoring any overall global factor, which physical state leaves the circuit?',
    conceptIntro:
        'On a basis state, Y produces a bit change and an overall factor of ±i. With two amplitudes present, trace both components before deciding what part is global and what part is relative.',
    numQubits: 1,
    initialQubitsStateString: '0',
    circuit: (circuit) {
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.hadamard),
        0,
        0,
        isDeletable: false,
      );
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.y),
        1,
        0,
        isDeletable: false,
      );
    },
    options: const [
      r'\( |+\rangle = (|0\rangle+|1\rangle)/\sqrt{2} \)',
      r'\( |-\rangle = (|0\rangle-|1\rangle)/\sqrt{2} \)',
      r'\( |+i\rangle = (|0\rangle+i|1\rangle)/\sqrt{2} \)',
      r'\( |-i\rangle = (|0\rangle-i|1\rangle)/\sqrt{2} \)',
    ],
    correctOptionIndex: 1,
    hints: const [
      'Apply Y separately to the |0⟩ and |1⟩ components, then factor out anything common to the whole vector.',
      'Y|+⟩ = i|1⟩/√2 − i|0⟩/√2. Factor out the common global phase before comparing the relative sign.',
    ],
    solutionExplanation:
        'Y|+⟩ = (i|1⟩−i|0⟩)/√2 = −i(|0⟩−|1⟩)/√2 = −i|−⟩. The factor −i is global, but the minus sign between the two components is relative, so the physical output is |−⟩ rather than |+⟩.',
  ),
  // M4 — infer the missing quarter-turn phase operation.
  FillTheGateLevel(
    title: 'A Quarter Turn',
    taskDescription:
        r'The first gate creates \( |+\rangle \). Which missing gate changes only the relative phase to produce \( |+i\rangle \)?',
    conceptIntro:
        'The magnitudes are already balanced. The missing operation must rotate the |1⟩ amplitude by the required amount without changing the balance.',
    numQubits: 1,
    initialQubitsStateString: '0',
    preBuiltGates: (circuit) {
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.hadamard),
        0,
        0,
        isDeletable: false,
      );
    },
    correctGate: Gate.fromIdentifier(SelectedGateType.s),
    options: [
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.t),
      Gate.fromIdentifier(SelectedGateType.s),
      Gate.fromIdentifier(SelectedGateType.x),
    ],
    solutionFinalVector: [
      [Complex(sqrt1_2, 0)],
      [Complex(0, sqrt1_2)],
    ],
    hints: const [
      'Compare the relative phase in |+⟩ with the relative phase in |+i⟩; their amplitude magnitudes are unchanged.',
      'You need a +π/2 rotation of the |1⟩ amplitude.',
      'S supplies the required quarter turn: S|+⟩ = |+i⟩.',
    ],
    solutionExplanation:
        'H first creates |+⟩. S leaves the |0⟩ amplitude unchanged and multiplies the |1⟩ amplitude by i, producing (|0⟩+i|1⟩)/√2 = |+i⟩. This is relative phase, not a global factor.',
  ),
  // X + Z + X
  ComposerLevel.fromBinaryString(
    // 5
    title: 'Phase Sandwich',
    taskDescription:
        r"Build the operator sandwich \( XZX \) and identify why its matrix is \( -Z \) but its physical action is equivalent to Z.",
    targetStateLabel: "Operator sandwich",
    targetStateExpression: "XZX = -Z ~ Z",
    conceptIntro:
        'Gates compose: applying multiple gates in sequence multiplies their matrices. '
        'Some operations cannot be applied directly to the current state — '
        'but they can be applied indirectly by first transforming into a convenient basis. '
        'A recurring quantum circuit pattern is to (1) transform the state into a useful form, '
        '(2) apply the desired operation, and (3) transform back. '
        'This "conjugation" trick — wrapping one gate inside two others — '
        'is a fundamental building block in quantum algorithm design.',
    hints: [
      'Z|0⟩ = |0⟩ — Z alone cannot phase-flip |0⟩. You need to flip the qubit to |1⟩ first.',
      'Sequence: X turns |0⟩→|1⟩, Z turns |1⟩→−|1⟩, X turns −|1⟩→−|0⟩.',
    ],
    solutionExplanation: 'XZX|0⟩ = −|0⟩. '
        'Step by step: X|0⟩ = |1⟩, then Z|1⟩ = −|1⟩, then X(−|1⟩) = −|0⟩. '
        'As matrices XZX = −Z. The overall minus sign is global phase, so XZX and Z implement '
        'the same physical transformation on a closed quantum state. The useful lesson is the '
        'conjugation identity, not treating −|0⟩ as a distinct physical target.',
    numQubits: 1,
    initialQubitsStateString: "0",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.y)
    ],
    solutionFinalVector: [
      [negOne],
      [Complex.zero()]
    ], // Target: -|0> state (e.g., XZX)
    validationMode: ValidationMode.unitary,
    targetUnitary: [
      [Complex(-1, 0), Complex.zero()],
      [Complex.zero(), Complex.one()],
    ],
  ),
  // M6 — compare the two basis inputs to H through prediction.
  CircuitReadingLevel(
    title: 'Same Balance, Different Sign',
    taskDescription:
        r'The circuit applies H to \( |1\rangle \). Which equal-weight state leaves the circuit?',
    conceptIntro:
        'H creates equal magnitudes from either basis input, but the input determines the relative sign. Predict the whole state, not only its measurement probabilities.',
    numQubits: 1,
    initialQubitsStateString: '1',
    circuit: (circuit) {
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.hadamard),
        0,
        0,
        isDeletable: false,
      );
    },
    options: const [
      r'\( |+\rangle = (|0\rangle+|1\rangle)/\sqrt{2} \)',
      r'\( |-\rangle = (|0\rangle-|1\rangle)/\sqrt{2} \)',
      r'\( |+i\rangle = (|0\rangle+i|1\rangle)/\sqrt{2} \)',
      r'\( |1\rangle \)',
    ],
    correctOptionIndex: 1,
    hints: const [
      'Equal computational-basis probabilities do not determine the relative sign.',
      'Compare the two Hadamard identities H|0⟩ = |+⟩ and H|1⟩ = |−⟩.',
    ],
    solutionExplanation:
        'H|1⟩ = (|0⟩−|1⟩)/√2 = |−⟩. H|0⟩ and H|1⟩ both give 50/50 computational-basis probabilities, but their relative signs differ and can later interfere differently.',
  ),
  // H + T
  ComposerLevel.fromBinaryString(
    title: 'An Eighth Turn',
    taskDescription:
        r"From \( |0\rangle \), create equal amplitudes whose \( |1\rangle \) component is one eighth of a full turn ahead: \( (|0\rangle + e^{i\pi/4}|1\rangle)/\sqrt{2} \).",
    targetStateLabel: "45° relative phase",
    targetStateExpression: "(|0⟩ + e^{iπ/4}|1⟩)/√2",
    conceptIntro:
        'Phase gates rotate only the phase of the |1⟩ amplitude by a fixed angle, leaving |0⟩ unchanged. '
        'On their own, phase gates are invisible to a single measurement — |e^(iφ)|² = 1 regardless of φ. '
        'Their power emerges when a qubit is first placed in superposition: '
        'the relative phase between |0⟩ and |1⟩ then affects how amplitudes interfere in subsequent steps. '
        'The target state has a specific phase on the |1⟩ component — '
        'use the target amplitudes to reason about which gate and angle you need.',
    hints: const [
      'Separate the job into creating equal magnitudes and then changing only their relative phase.',
      'Look for the available phase operation whose angle is π/4 rather than π/2 or π.',
      'After H creates |+⟩, T supplies the required π/4 relative-phase turn.',
    ],
    solutionExplanation:
        'H creates (|0⟩+|1⟩)/√2. T then multiplies the |1⟩ amplitude by e^(iπ/4), '
        'giving (|0⟩ + e^(iπ/4)|1⟩)/√2. '
        'T is fundamental to quantum computing — it is one of the gates needed for universal quantum computation.',
    numQubits: 1,
    initialQubitsStateString: "0",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.y),
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.t),
      Gate.fromIdentifier(SelectedGateType.z)
    ],
    solutionFinalVector: [
      [Complex(sqrt1_2)],
      [Complex(0.5, 0.5)]
    ], // Target: |+> state
  ),
  // M8 — apply the same quarter-turn idea from a different balanced state.
  FillTheGateLevel(
    title: 'Turn from the Opposite Side',
    taskDescription:
        r'The fixed gates prepare \( |-\rangle \). Which missing gate advances the relative phase by a quarter turn to produce \( |-i\rangle \)?',
    conceptIntro:
        'A quarter-turn phase operation acts on every equatorial starting point, not only |+⟩. Trace the phase already present before choosing the missing gate.',
    numQubits: 1,
    initialQubitsStateString: '0',
    preBuiltGates: (circuit) {
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.hadamard),
        0,
        0,
        isDeletable: false,
      );
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.z),
        1,
        0,
        isDeletable: false,
      );
    },
    correctGate: Gate.fromIdentifier(SelectedGateType.s),
    options: [
      Gate.fromIdentifier(SelectedGateType.t),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.s),
      Gate.fromIdentifier(SelectedGateType.x),
    ],
    solutionFinalVector: [
      [Complex(sqrt1_2, 0)],
      [Complex(0, -sqrt1_2)],
    ],
    hints: const [
      'The fixed circuit has already placed the |1⟩ amplitude at phase π relative to |0⟩.',
      'The target relative phase is −π/2, which is the same direction as 3π/2. How large is the required additional turn?',
      'A +π/2 phase turn maps |−⟩ to |−i⟩, so the missing gate is S.',
    ],
    solutionExplanation:
        'H then Z prepares |−⟩, whose |1⟩ amplitude has phase π. S adds π/2, giving 3π/2 ≡ −π/2 and therefore |−i⟩. This transfers the quarter-turn idea to a different balanced starting state.',
  ),
  // M9 — computational-basis sampling cannot expose relative phase.
  MeasurementLabLevel(
    title: 'What the Histogram Hides',
    taskDescription:
        r'This circuit prepares a balanced state with a relative minus sign. Measure it repeatedly in the computational basis and inspect the histogram before reading the explanation.',
    conceptIntro:
        'A measurement histogram reveals amplitude magnitudes in the chosen basis. Run enough trials to decide what the data does—and does not—tell you about the phase in the prepared state.',
    numQubits: 1,
    initialQubitsStateString: '0',
    preBuiltCircuit: (circuit) {
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.hadamard),
        0,
        0,
        isDeletable: false,
      );
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.z),
        1,
        0,
        isDeletable: false,
      );
    },
    requiredMeasurements: 20,
    hints: const [
      'Watch whether either computational-basis result is favoured as the sample count grows.',
      'Computational-basis probabilities depend on amplitude magnitudes, not directly on their relative sign.',
      'The |+⟩ and |−⟩ states both produce a 50/50 Z-basis histogram; a basis-changing operation is needed to reveal their relative phase.',
    ],
    solutionExplanation:
        'The circuit prepares |−⟩, yet repeated computational-basis measurements approach 50% |0⟩ and 50% |1⟩—the same histogram as |+⟩. The states are physically different because of relative phase, but this measurement basis cannot distinguish them. Interference after a basis change can.',
  ),
  // H(1) + X(0)
  ComposerLevel.fromBinaryString(
    // 10
    title: 'Independent, Not Entangled',
    taskDescription:
        r"From \( |00\rangle \), create \( (|01\rangle + |11\rangle)/\sqrt{2} \) using only independent single-qubit preparation.",
    targetStateLabel: "|+⟩⊗|1⟩",
    targetStateExpression: "|+⟩⊗|1⟩ = (|01⟩ + |11⟩)/√2",
    conceptIntro: 'Two-qubit systems are described by tensor products. '
        'When no controlled gate connects them, each qubit can be operated independently. '
        'The full state vector has 2² = 4 entries: |00⟩, |01⟩, |10⟩, |11⟩. '
        'A product (non-entangled) state like |+⟩⊗|1⟩ factors into separate single-qubit states.',
    hints: const [
      'Factor the target into a state for each qubit. One factor is fixed while the other is balanced.',
      'No conditional relationship is needed: prepare each factor locally.',
      'H on Q1 creates the balanced factor; X on Q0 prepares the fixed |1⟩ factor.',
    ],
    solutionExplanation:
        'H on Q1 gives (|0⟩+|1⟩)/√2 on qubit 1. X on Q0 flips qubit 0 to |1⟩. '
        'Combining via tensor product: (|0⟩+|1⟩)/√2 ⊗ |1⟩ = (|01⟩+|11⟩)/√2. '
        'This is a product state — the two qubits are independent and not entangled.',
    numQubits: 2,
    initialQubitsStateString: "00",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.z)
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex(sqrt1_2, 0)],
      [Complex.zero()],
      [Complex(sqrt1_2, 0)],
    ], // Target: (1/sqrt(2))|01> + (1/sqrt(2))|11> (Solution: H on Q0, X on Q1, CNOT(0,1))
  ),
  // M11 — trace accumulated relative phase without Composer trial-and-error.
  CircuitReadingLevel(
    title: 'Follow the Phase Around',
    taskDescription:
        r'Trace the fixed H → S → Z circuit from \( |0\rangle \). Which equatorial state is the output?',
    conceptIntro:
        'Phase operations accumulate in order. Keep the |0⟩ amplitude as a reference and follow only how the |1⟩ amplitude turns.',
    numQubits: 1,
    initialQubitsStateString: '0',
    circuit: (circuit) {
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.hadamard),
        0,
        0,
        isDeletable: false,
      );
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.s),
        1,
        0,
        isDeletable: false,
      );
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.z),
        2,
        0,
        isDeletable: false,
      );
    },
    options: const [
      r'\( |+\rangle = (|0\rangle+|1\rangle)/\sqrt{2} \)',
      r'\( |-\rangle = (|0\rangle-|1\rangle)/\sqrt{2} \)',
      r'\( |+i\rangle = (|0\rangle+i|1\rangle)/\sqrt{2} \)',
      r'\( |-i\rangle = (|0\rangle-i|1\rangle)/\sqrt{2} \)',
    ],
    correctOptionIndex: 3,
    hints: const [
      'After H, both amplitudes are present. S and Z then change only their relative phase.',
      'Add the phase turns on |1⟩: π/2 followed by π.',
      'The total is 3π/2, equivalent to −π/2, so the |1⟩ amplitude is −i relative to |0⟩.',
    ],
    solutionExplanation:
        'H creates |+⟩. S advances the |1⟩ amplitude by π/2 to produce |+i⟩; Z adds π more. The accumulated phase is 3π/2 ≡ −π/2, so the output is |−i⟩.',
  ),
  // (H + S + Z) + S + H + X
  ComposerLevel.fromBinaryString(
    title: 'Uncomputing a Phase State',
    taskDescription:
        r"You're at \( (|0\rangle - i|1\rangle)/\sqrt{2} \). Transform this state back to \( |1\rangle \).",
    targetStateExpression: "|1⟩",
    conceptIntro:
        'Quantum circuits are reversible — every operation can be undone. '
        'The pre-inserted gates H→S→Z have already transformed |0⟩ into |-i⟩ = (|0⟩−i|1⟩)/√2. '
        'Your task is to find the continuation that drives this state all the way to |1⟩. '
        'This "uncomputation" pattern is essential in quantum algorithms to clean up ancilla qubits.',
    hints: [
      'You start from |-i⟩ = (|0⟩−i|1⟩)/√2 (the output of the pre-inserted H, S, Z). '
          'Think about what gate maps −i|1⟩ → +|1⟩.',
      'S·(−i|1⟩) = i·(−i)|1⟩ = |1⟩ — so S collapses the |1⟩ phase. '
          'After S you have |+⟩. H then maps |+⟩→|0⟩, and X flips to |1⟩.',
    ],
    solutionExplanation:
        'Starting from |-i⟩: S converts −i phase to 1 (S·(−i)=−i·i=1), giving |+⟩. '
        'H|+⟩ = |0⟩. X|0⟩ = |1⟩. '
        'Sequence to add: S → H → X. '
        'Together with the pre-inserted H→S→Z, the full 6-gate circuit maps |0⟩ → |1⟩.',
    numQubits: 1,
    initialQubitsStateString:
        "0", // User must reach the initial state first, then transform.
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.s),
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.y)
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.one()]
    ], // Target: |1> state (e.g., first create initial state with H S Z, then apply S H X)
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.s), 1, 0,
          isDeletable: false);
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.z), 2, 0,
          isDeletable: false);
    },
  ),
  // H + S + T + Z
  ComposerLevel.fromBinaryString(
    title: 'T† — Inverse Phase Gate',
    taskDescription:
        r"From \( |0\rangle \), reach \( (|0\rangle + e^{-i\pi/4}|1\rangle)/\sqrt{2} \).",
    targetStateLabel: "T†|+⟩",
    targetStateExpression: "T†|+⟩ = (|0⟩ + e^{-iπ/4}|1⟩)/√2",
    conceptIntro:
        'T† (T-dagger, also written T⁻¹) is the inverse of the T gate. '
        'Where T rotates the |1⟩ phase by +π/4, T† rotates by −π/4. '
        'T† is not directly available in your toolbar, but like many quantum gates '
        'it can be constructed by combining simpler gates whose phase rotations add up correctly. '
        'Finding such decompositions is a core quantum computing skill.',
    hints: [
      'Start with H to create |+⟩. Then you need a net phase of −π/4 on |1⟩.',
      'T adds +π/4, S adds +π/2, Z adds +π. Total T+S+Z = π/4+π/2+π = 7π/4 ≡ −π/4 (mod 2π). '
          'Sequence: H → T → S → Z.',
    ],
    solutionExplanation: 'H gives (|0⟩+|1⟩)/√2. '
        'T adds phase +π/4 → e^(iπ/4). '
        'S adds +π/2 → e^(i3π/4). '
        'Z adds +π → e^(i7π/4) = e^(−iπ/4). '
        'Final state: (|0⟩ + e^(−iπ/4)|1⟩)/√2. '
        'This is exactly what T†|+⟩ produces — constructed from T, S, Z.',
    numQubits: 1,
    initialQubitsStateString: "0",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.t),
      Gate.fromIdentifier(SelectedGateType.s),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.y)
    ],
    solutionFinalVector: [
      [Complex(sqrt1_2, 0)],
      [Complex(0.5, -0.5)]
    ], // Target: HZ T |0> (HT then Z) or (H then T.conjugate())
  ),
  // CX(0,1)
  ComposerLevel.fromBinaryString(
    title: 'CNOT Gate',
    taskDescription:
        r"From \( |10\rangle \), create a circuit where Qubit 0 will 'mirror' the state of Qubit 1. The final state should be \( |11\rangle \).",
    targetStateExpression: "|11⟩",
    conceptIntro:
        'The CNOT (Controlled-NOT, CX) gate is the fundamental two-qubit gate. '
        'It has a "control" qubit and a "target" qubit: the target flips if and only if the control is |1⟩, '
        'and is left unchanged if the control is |0⟩. '
        'CNOT is the quantum equivalent of classical XOR: target_out = target ⊕ control. '
        'Before applying it, identify which qubit should be the control and which the target '
        'based on the current state and the desired outcome.',
    hints: [
      'Kets are written |Q1 Q0⟩, so in |10⟩, Q1=1 and Q0=0. You want Q0 to flip to 1.',
      'Use CNOT with Q1 as control and Q0 as target. Q1=1 triggers the condition, so Q0 flips: 0→1, giving |11⟩.',
    ],
    solutionExplanation: 'CNOT(Q1→Q0)|10⟩ = |11⟩. '
        'Q1=1 triggers the flip: Q0 goes from 0 to 1. '
        'Equivalently: Q0_new = Q0 ⊕ Q1 = 0 ⊕ 1 = 1. '
        'CNOT combined with single-qubit gates forms a universal gate set for quantum computing.',
    numQubits: 2,
    initialQubitsStateString: "10",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.y),
      Gate.fromIdentifier(SelectedGateType.z)
    ],
    canonicalSolution: CanonicalComposerSolution([
      const CanonicalCircuitStep.controlled(
        SelectedGateType.cnot,
        controlQubit: 1,
        targetQubit: 0,
      ),
    ]),
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ], // Target: |00>
  ),
  // CX(1,0)
  ComposerLevel.fromBinaryString(
    // 15
    title: 'CNOT: Swapping Control & Target',
    taskDescription: r"Transform \( |01\rangle \) to \( |11\rangle \).",
    targetStateExpression: "|11⟩",
    conceptIntro:
        'CNOT is not symmetric — swapping the roles of the control and target qubit '
        'produces a completely different operation. '
        'The key question before applying CNOT is always: which qubit is in |1⟩ and should act '
        'as the "condition", and which qubit needs to be flipped? '
        'Getting the control and target assignment wrong means the condition is never met '
        'and the circuit leaves the state unchanged.',
    hints: [
      'Kets are written |Q1 Q0⟩, so in |01⟩, Q1=0 and Q0=1. You need Q1 to flip to 1.',
      'Use CNOT with Q0 as control (Q0=1 triggers the condition) and Q1 as target. '
          'CNOT(Q0→Q1)|01⟩ = |11⟩.',
    ],
    solutionExplanation: 'CNOT(Q0→Q1)|01⟩ = |11⟩. '
        'Q0=1 is the control, so Q1 flips: 0→1. '
        'Compare with level 14 where the roles were reversed. '
        'Note: CNOT(Q1→Q0) on |01⟩ would give |01⟩ unchanged (Q1=0 does not trigger).',
    numQubits: 2,
    initialQubitsStateString: "01",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.y)
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()], // |11>
      [Complex.one()],
    ], // Target: |11> (CNOT_10 |01> = |11>)
  ),
  // CX (0,2)
  ComposerLevel.fromBinaryString(
    title: '3-Qubit CNOT',
    taskDescription:
        r"Explore 3 qubits! Transform \( |101\rangle \) to \( |100\rangle \).",
    targetStateExpression: "|100⟩",
    conceptIntro:
        'CNOT can connect any two qubits in a multi-qubit register — they do not need to be adjacent. '
        'A 3-qubit system has a state vector with 2³=8 entries. '
        'Here |101⟩ means Q2=1, Q1=0, Q0=1. '
        'Applying CNOT to non-adjacent qubits is a key building block for multi-qubit algorithms.',
    hints: [
      'Q2=1 and Q0=1 in |101⟩. You want to flip Q0 from 1 to 0. Which qubit can be the control?',
      'Use CNOT with Q2 as control and Q0 as target. Q2=1 triggers the flip: Q0 goes 1→0, giving |100⟩.',
    ],
    solutionExplanation: 'CNOT(Q2→Q0)|101⟩ = |100⟩. '
        'Q2=1 is the control, so Q0 flips: 1→0. Q1 is untouched. '
        'In the 8-entry state vector (|000⟩…|111⟩), |100⟩ is index 4 (big-endian). '
        'This level shows that CNOT works over any qubit distance.',
    numQubits: 3,
    initialQubitsStateString: "101", // |000> state
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.y)
    ],
    solutionFinalVector: [
      // CNOT(Q0, Q2) applied to |000> results in |000>
      [Complex.zero()], [Complex.zero()], [Complex.zero()], [Complex.zero()],
      [Complex.one()], [Complex.zero()], [Complex.zero()], [Complex.zero()],
    ],
  ),
  // Fixed CX(0,1) + CX(0,1)
  ComposerLevel.fromBinaryString(
    title: 'Uncomputing with CNOT',
    taskDescription:
        r"A fixed CNOT changed \( |11\rangle \) into \( |01\rangle \). Restore \( |11\rangle \).",
    targetStateExpression: "|11⟩",
    conceptIntro:
        'CNOT is reversible and self-inverse: applying the same controlled operation twice gives the identity, '
        'CNOT·CNOT = I. The fixed CNOT uses Q0 as control and Q1 as target, so it has already changed '
        '|11⟩ to |01⟩. Use CNOT\'s inverse behaviour to restore what came before.',
    hints: [
      'The fixed operation was CNOT(Q0→Q1). Its control Q0 is still 1 in |01⟩.',
      'Apply the same CNOT(Q0→Q1) again. Q0=1 makes Q1 flip 0→1, restoring |11⟩.',
    ],
    solutionExplanation:
        'The fixed CNOT(Q0→Q1) changed |11⟩ to |01⟩. Applying the identical CNOT again '
        'flips Q1 back from 0 to 1 because Q0 remains 1: |01⟩ → |11⟩. '
        'Therefore CNOT(Q0→Q1)·CNOT(Q0→Q1) = I for this state, demonstrating how a controlled computation can be uncomputed.',
    numQubits: 2,
    initialQubitsStateString: "11",
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertDoublePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.cnot),
        0,
        1,
        0,
        isDeletable: false,
      );
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.z),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ], // Target: |11> (apply the fixed CNOT topology again)
  ),
  // CCX (1,0,2)
  ComposerLevel.fromBinaryString(
    title: 'Toffoli Gate (CCX)',
    taskDescription: r"Turn \( |101\rangle \) into \( |111\rangle \).",
    targetStateExpression: "|111⟩",
    conceptIntro:
        'The Toffoli gate (CCX, CCNOT) has two control qubits and one target. '
        'It flips the target only when BOTH controls are |1⟩ — making it a quantum AND gate. '
        'Truth table for the target bit: target_out = target ⊕ (ctrl1 AND ctrl2). '
        'Toffoli is universal for classical reversible computation.',
    hints: [
      'In |101⟩: Q0=1, Q1=0, Q2=1. You want Q1 to flip to 1. '
          'Which two qubits are both |1⟩ and can serve as the AND condition?',
      'Q0=1 AND Q2=1 satisfies the Toffoli condition. Set Q0 and Q2 as controls, Q1 as target. '
          'CCX(ctrl:Q0,Q2; target:Q1)|101⟩ = |111⟩.',
    ],
    solutionExplanation:
        'CCX with controls Q0,Q2 and target Q1: Q0=1 AND Q2=1 → Q1 flips: 0→1. '
        'Result: |111⟩. '
        'This is equivalent to Q1_new = Q1 ⊕ (Q0 AND Q2) = 0 ⊕ (1 AND 1) = 1. '
        'Toffoli (CCX) combined with the Hadamard gate forms a universal gate set for '
        'quantum computation, and on its own it is universal for classical reversible logic.',
    numQubits: 3,
    initialQubitsStateString: "101", // |000> state
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.ccnot),
      Gate.fromIdentifier(SelectedGateType.z),
    ],
    canonicalSolution: CanonicalComposerSolution([
      const CanonicalCircuitStep.toffoli(
        controlQubit: 0,
        secondControlQubit: 2,
        targetQubit: 1,
      ),
    ]),
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ],
    validationMode: ValidationMode.unitary,
    targetUnitary: [
      [
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
      ],
    ],
  ),
  // CCX(0,3,1)
  ComposerLevel.fromBinaryString(
    title: 'Toffoli: Choose Your Controls',
    taskDescription:
        r"From \( |1001\rangle \), transform the state to \( |1011\rangle \).",
    targetStateExpression: "|1011⟩",
    conceptIntro:
        'The Toffoli gate is flexible — any two qubits can be the controls and '
        'any distinct qubit can be the target. Compare the initial and target kets to identify '
        'which qubit must change, then choose two controls that are both |1⟩. '
        'A control on the unchanged Q2=0 wire would prevent CCX from firing.',
    hints: [
      'Compare |1001⟩ with |1011⟩: only Q1 must change. Q0 and Q3 are 1, while Q2 is 0.',
      'Set Q0 and Q3 as controls and Q1 as target. Both controls are 1, so Q1 flips: 0→1. '
          'Using Q2 as a control would leave the state unchanged.',
    ],
    solutionExplanation:
        'CCX(ctrl:Q0,Q3; target:Q1)|1001⟩ = |1011⟩. Comparing the kets identifies Q1 as the target. '
        'Q0=1 AND Q3=1 activates the gate, while choosing Q2=0 as either control would prevent the target from flipping. '
        'Unlike the first Toffoli challenge, this requires inferring the topology among four possible wires.',
    numQubits: 4,
    initialQubitsStateString: "1001",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.ccnot),
      Gate.fromIdentifier(SelectedGateType.z),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
    ], // Target: |1011>
  ),
  // (CCNOT(0,1,2)) + CCNOT(0,1,2)
  ComposerLevel.fromBinaryString(
    // LEVEL 20
    title: 'Toffoli Self-Inverse',
    taskDescription:
        r"You are given a 3-qubit circuit already in the state \( |111\rangle \). Transform this state back to \( |110\rangle \).",
    targetStateExpression: "|110⟩",
    conceptIntro:
        'Like X and CNOT, the Toffoli gate is its own inverse: CCX·CCX = I. '
        'Applying CCX twice in a row restores the original state, because flipping a bit twice returns it to its start. '
        'The pre-inserted CCX has controls Q1 and Q2 and target Q0; it has already taken |110⟩ → |111⟩. '
        'Your task demonstrates a fundamental property: every quantum gate is unitary and reversible.',
    hints: [
      'The pre-inserted CCX(Q1,Q2→Q0) flipped Q0: 0→1, giving |111⟩. You start from |111⟩.',
      'Since CCX is self-inverse, applying the same CCX once more will flip Q0 back: 1→0. Result: |110⟩.',
    ],
    solutionExplanation:
        'CCX is self-inverse: applying it again with the same qubit assignment undoes the previous flip. '
        'CCX(ctrl:Q1,Q2; target:Q0)|111⟩ = |110⟩ (Q1=1 AND Q2=1 → Q0 flips: 1→0). '
        'This reversibility is not optional in quantum computing — all gates must be unitary (reversible). '
        'It distinguishes quantum from classical computation, where AND and OR are irreversible.',
    numQubits: 3,
    initialQubitsStateString: "110", // Base for pre-inserted gates
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertTriplePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.ccnot), 0, 0, 1, 2,
          isDeletable: false);
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.ccnot),
      Gate.fromIdentifier(SelectedGateType.z)
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
      [Complex.zero()],
    ], // Target: |110> (Solution: Apply CCNOT again)
  ),
  // X(2) + CCNOT(0,1,2)
  ComposerLevel.fromBinaryString(
    title: 'Toffoli as AND Gate',
    taskDescription:
        r"From \( |010\rangle \), transform the state to \( |111\rangle \).",
    targetStateExpression: "|111⟩",
    conceptIntro:
        'The Toffoli gate computes a quantum AND: CCX(ctrl₁,ctrl₂→tgt) sets '
        'tgt ← tgt ⊕ (ctrl₁ AND ctrl₂). '
        'For the AND to fire, BOTH control qubits must be |1⟩. '
        'Inspect the initial state carefully: if any intended control qubit is |0⟩, '
        'the Toffoli condition will never be satisfied and the target will not flip. '
        'You may need to prepare one or more qubits before applying CCX.',
    hints: [
      'CCX flips the target only when BOTH controls are |1⟩. '
          'In |010⟩ only Q1=1 — you need a second qubit to also be |1⟩ first.',
      'Apply X on Q0: |010⟩ → |011⟩. Now CCX with Q0 and Q1 as controls, Q2 as target: '
          'both controls are 1, so Q2 flips: 0→1, giving |111⟩.',
    ],
    solutionExplanation: 'X flips Q0: |010⟩ → |011⟩. '
        'CCX(ctrl:Q0,Q1; target:Q2): Q0∧Q1 = 1∧1 = 1, so Q2 flips: 0→1. '
        'Result: |111⟩. '
        'This is the quantum AND circuit: Q2 stores Q0 AND Q1, '
        'while Q0 and Q1 are left unchanged (reversibility).',
    numQubits: 3,
    initialQubitsStateString: "010",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.ccnot),
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.y)
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ], // Target: |111> (1 AND 1 = 1, stored on Q2)
  ),
  // H + CX
  ComposerLevel.fromBinaryString(
    title: 'First Bell State Φ⁺',
    taskDescription:
        r"Entangle two qubits! Create the Bell state \( |00\rangle + |11\rangle\).",
    targetStateLabel: "|Φ⁺⟩",
    targetStateExpression: "|Φ⁺⟩ = (|00⟩ + |11⟩)/√2",
    conceptIntro: 'Entanglement is the defining feature of quantum mechanics. '
        'The Bell state Φ⁺ = (|00⟩+|11⟩)/√2 cannot be written as (state of Q0)⊗(state of Q1). '
        'After creating it, measuring either qubit instantly determines the other — '
        'both are always 0 or always 1, with 50% probability each. '
        'This perfect correlation persists regardless of the distance between the qubits.',
    hints: [
      'H on Q0 creates (|0⟩+|1⟩)/√2 ⊗ |0⟩ = (|00⟩+|10⟩)/√2. '
          'This is still a product state — the qubits are not yet entangled.',
      'Apply CNOT(Q0→Q1) next: |00⟩→|00⟩ (Q0=0, no flip), |10⟩→|11⟩ (Q0=1, flip Q1). '
          'Result: (|00⟩+|11⟩)/√2 = Φ⁺. The two qubits are now entangled.',
    ],
    solutionExplanation:
        'H on Q0 followed by CNOT(Q0→Q1) creates Φ⁺ = (|00⟩+|11⟩)/√2. '
        'The CNOT correlates Q1 with Q0: when Q0 is |1⟩, Q1 flips too. '
        'The result is inseparable — this is the canonical Bell state creation circuit, '
        'used as the first step in quantum teleportation and superdense coding.',
    numQubits: 2,
    initialQubitsStateString: "00", // |00> state
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.z)
    ],
    solutionFinalVector: [
      [Complex(sqrt1_2)],
      [Complex.zero()],
      [Complex.zero()],
      [Complex(sqrt1_2)],
    ], // Target: (|00> + |11>)/sqrt(2)
  ),
  // H + CX
  ComposerLevel.fromBinaryString(
    title: 'Bell State Ψ⁺',
    taskDescription:
        r"From \( |01\rangle \), create the Bell state \( |\Psi^+\rangle = (|01\rangle + |10\rangle)/\sqrt{2} \).",
    targetStateLabel: "|Ψ⁺⟩",
    targetStateExpression: "|Ψ⁺⟩ = (|01⟩ + |10⟩)/√2",
    conceptIntro:
        'There are four Bell states, each a maximally-entangled two-qubit state. '
        'Ψ⁺ = (|01⟩+|10⟩)/√2 is anti-correlated: measuring one qubit always gives the '
        'opposite result on the other. '
        'The Bell states differ from each other by local single-qubit operations — '
        'the initial state before entangling determines which Bell state the circuit produces. '
        'Compare the target Ψ⁺ to Φ⁺ from level 22 and think about what is different.',
    hints: [
      'The initial state has one qubit as |1⟩ and one as |0⟩. '
          'Apply H to the qubit that is in |0⟩ to create a superposition without a minus sign.',
      'H on the |0⟩ qubit gives (|0⟩+|1⟩)/√2. '
          'Then apply CNOT with the superposed qubit as control — it will flip the |1⟩ qubit '
          'only for the |1⟩ component of the superposition. Result: (|01⟩+|10⟩)/√2 = Ψ⁺.',
    ],
    solutionExplanation:
        'H on the |0⟩ qubit creates superposition: |1⟩⊗(|0⟩+|1⟩)/√2 = (|10⟩+|11⟩)/√2. '
        'CNOT with that qubit as control: |11⟩ → |01⟩ (control=1, flip the other qubit). '
        'Result: (|10⟩+|01⟩)/√2 = Ψ⁺. '
        'Every Bell state differs from the others by a local X or Z applied to one qubit.',
    numQubits: 2,
    initialQubitsStateString: "10",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.x)
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex(sqrt1_2, 0)],
      [Complex(sqrt1_2, 0)],
      [Complex.zero()],
    ], // Target: (1/sqrt(2))|01> + (1/sqrt(2))|10>
  ),
  // (H + CX) + H + CX
  ComposerLevel.fromBinaryString(
    title: 'Disentangling a Bell State',
    taskDescription:
        r"Time for disentangling Bell State. Can you reverse the process to get back to \( |00\rangle \)?",
    targetStateExpression: "|00⟩",
    conceptIntro:
        'Quantum circuits are reversible — every entangling operation can be undone. '
        'The pre-inserted circuit created the Bell state Φ⁺. '
        'Since each gate used is self-inverse (applying the same gate twice returns to the start), '
        'the reversal follows a simple principle: apply the same gates, but in the opposite order. '
        'This "Bell measurement" circuit is the decoder in quantum teleportation.',
    hints: [
      'To reverse a sequence of self-inverse gates, apply them in reverse order. '
          'The pre-inserted circuit was H→CNOT, so the reversal is CNOT→H.',
      'Apply CNOT(Q0→Q1) to Φ⁺: it un-entangles the state back to (|00⟩+|10⟩)/√2. '
          'Then H on Q0 maps |+⟩=|0⟩+|1⟩/√2 → |0⟩. Final state: |00⟩.',
    ],
    solutionExplanation:
        'CNOT(Q0→Q1) on Φ⁺=(|00⟩+|11⟩)/√2: |11⟩→|10⟩, giving (|00⟩+|10⟩)/√2. '
        'H on Q0: (|0⟩+|1⟩)/√2 → |0⟩. Final: |00⟩. '
        'The reverse circuit (CNOT→H) is the Bell-basis measurement used in '
        'quantum teleportation to decode the transmitted qubit.',
    numQubits: 2,
    initialQubitsStateString: "00",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.y),
      Gate.fromIdentifier(SelectedGateType.cnot)
    ],
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
      circuit.insertDoublePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.cnot), 1, 1, 0,
          isDeletable: false);
    },
    solutionFinalVector: [
      [Complex.one()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
    ], // Target: |00>
  ),
  // H + CX + Z(1)
  ComposerLevel.fromBinaryString(
    // 25
    title: 'Bell State Ψ⁻',
    taskDescription:
        r"From \( |10\rangle \), create the Bell state \( |\Psi^-\rangle = (|01\rangle - |10\rangle)/\sqrt{2} \).",
    targetStateLabel: "|Ψ⁻⟩",
    targetStateExpression: "|Ψ⁻⟩ = (|01⟩ - |10⟩)/√2",
    conceptIntro:
        'Ψ⁻ = (|01⟩−|10⟩)/√2 is the only Bell state antisymmetric under qubit swap '
        '(swapping the two qubits gives −Ψ⁻). It is known as the "singlet" state in physics. '
        'Ψ⁻ and Ψ⁺ differ only by a relative sign between their two terms. '
        'The four Bell states are all related to each other by simple local single-qubit operations — '
        'think about what kind of operation introduces a sign change to one of the two terms.',
    hints: [
      'First create Ψ⁺: apply H to Q0 (the top qubit, which starts as |0⟩), then CNOT with '
          'Q0 as control and Q1 as target (same approach as level 23). '
          'You will have (|01⟩+|10⟩)/√2.',
      'Now apply Z to Q1 (the bottom qubit, which starts as |1⟩). '
          'Z flips the sign of the |1⟩ component only. '
          'In the |10⟩ term Q1=1, so Z gives −|10⟩; in the |01⟩ term Q1=0, so it is unchanged. '
          'Result: (|01⟩−|10⟩)/√2 = Ψ⁻. '
          'Important: Z on Q0 flips the |01⟩ term instead, giving −Ψ⁻ which does NOT match.',
    ],
    solutionExplanation:
        'H on Q0 (top, starts as |0⟩) + CNOT (Q0 control → Q1 target) gives Ψ⁺=(|01⟩+|10⟩)/√2. '
        'Z on Q1 flips the phase of the |10⟩ term (Q1=1 there) while leaving the |01⟩ term unchanged (Q1=0): Ψ⁺ → Ψ⁻. '
        'Only Z on Q1 works — Z on Q0 flips the |01⟩ term (Q0=1 there), producing −Ψ⁻ instead.',
    numQubits: 2,
    initialQubitsStateString: "10",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.y)
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex(sqrt1_2, 0)],
      [Complex(-sqrt1_2, 0)],
      [Complex.zero()],
    ], // Target: (1/sqrt(2))|01> - (1/sqrt(2))|10> (Solution: H on Q0, CNOT(Q0→Q1), Z on Q1)
  ),
  // H + CX + Z(0) (or Z(1)). It can have 2 solution potentially, with Z(0) + Z(1)
  ComposerLevel.fromBinaryString(
    title: 'Bell State Φ⁻',
    taskDescription:
        r"From \( |00\rangle \), prepare the Bell state \( |\Phi^-\rangle = (|00\rangle - |11\rangle)/\sqrt{2} \). Either qubit can receive the final Z phase flip, so two equivalent circuit solutions are possible.",
    targetStateLabel: "|Φ⁻⟩",
    targetStateExpression: "|Φ⁻⟩ = (|00⟩ - |11⟩)/√2",
    conceptIntro:
        'The four Bell states — Φ⁺, Φ⁻, Ψ⁺, Ψ⁻ — form a complete orthonormal basis for '
        'two-qubit space. Any two-qubit state can be expanded in the Bell basis. '
        'Φ⁻ = (|00⟩−|11⟩)/√2 differs from Φ⁺ only by the sign of the |11⟩ term. '
        'Due to the entanglement symmetry of Bell states, more than one local single-qubit operation '
        'can achieve this sign change — two solutions are accepted here.',
    hints: [
      'Start as in level 22: H on Q0, then CNOT(Q0→Q1). This gives Φ⁺=(|00⟩+|11⟩)/√2.',
      'Now flip the sign of |11⟩. Z on any qubit flips the sign when that qubit is |1⟩ — '
          'since both qubits are |1⟩ in the |11⟩ term, Z on either one converts Φ⁺ to Φ⁻.',
    ],
    solutionExplanation: 'H+CNOT from |00⟩ gives Φ⁺=(|00⟩+|11⟩)/√2. '
        'Z on Q0 flips the |11⟩ sign (Q0=1): (|00⟩−|11⟩)/√2 = Φ⁻. '
        'Alternatively Z on Q1 achieves the same result — '
        'both are valid because in an entangled state local operations can have global effects.',
    numQubits: 2,
    initialQubitsStateString: "00",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.y),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.s),
      Gate.fromIdentifier(SelectedGateType.t)
    ], // Wide range of gates
    solutionFinalVector: [
      [Complex(sqrt1_2, 0)],
      [Complex.zero()],
      [Complex.zero()],
      [Complex(-sqrt1_2, 0)],
    ], // Target: (1/sqrt(2))|00> - (1/sqrt(2))|11>
  ),
  // (H + CX + Z) + Z + CX + H
  ComposerLevel.fromBinaryString(
    title: 'Uncomputing Φ⁻',
    taskDescription:
        r"This circuit is pre-configured. Your task is to transform this state back to \( |00\rangle \).",
    targetStateExpression: "|00⟩",
    conceptIntro:
        'The pre-inserted H→CNOT→Z sequence has created Φ⁻=(|00⟩−|11⟩)/√2. '
        'To reverse an entangled state, apply the inverse operations in reverse order. '
        'Since all three gates here are self-inverse, their inverses are the gates themselves — '
        'the only question is what order to apply them. '
        'Work backwards through the pre-inserted sequence to determine what to add. '
        'This reversal pattern — called "uncomputation" — is essential in quantum algorithms '
        'for resetting ancilla qubits without measurement.',
    hints: [
      'The pre-inserted circuit is H→CNOT→Z. '
          'To undo it, apply the inverse in reverse order: Z, then CNOT, then H.',
      'Z on Q0 undoes the pre-inserted Z: Φ⁻→Φ⁺=(|00⟩+|11⟩)/√2. '
          'CNOT(Q0→Q1) disentangles: (|00⟩+|10⟩)/√2. '
          'H on Q0 maps |+⟩→|0⟩. Final: |00⟩.',
    ],
    solutionExplanation: 'Z on Q0: Φ⁻ → Φ⁺. '
        'CNOT(Q0→Q1): Φ⁺ → (|00⟩+|10⟩)/√2. '
        'H on Q0: |+⟩ → |0⟩. Final: |00⟩. '
        'Total: Z→CNOT→H — the exact reverse of the pre-inserted H→CNOT→Z. '
        'Uncomputation is essential in quantum algorithms to reset ancilla qubits without measurement.',
    numQubits: 2,
    initialQubitsStateString: "00", // The simulation starts from |00>
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
      circuit.insertDoublePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.cnot), 1, 1, 0,
          isDeletable: false);
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.z), 2, 0,
          isDeletable: false);
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.x)
    ],
    solutionFinalVector: [
      [Complex.one()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
    ], // Target: |00> (Solution: Z on Q0, CNOT(0,1), H on Q0 to reverse)
  ),
  // CX(0,1) +  CX(1,0)
  ComposerLevel.fromBinaryString(
    title: 'SWAP via Three CNOTs',
    taskDescription:
        r"From \( |10\rangle \), swap the states of the two qubits to achieve \( |01\rangle \). This can be done using only CX gates.",
    targetStateExpression: "|01⟩",
    conceptIntro:
        'A SWAP gate exchanges the states of two qubits: SWAP|ab⟩ = |ba⟩. '
        'There is no SWAP gate in your toolbar, but it can be constructed from gates you already know. '
        'Think about how to use CNOT to transfer information between qubits step by step: '
        'each CNOT propagates part of one qubit\'s value into the other. '
        'A sequence of CNOTs in the right order and direction can implement a complete qubit exchange. '
        'This identity holds for any input state, including superpositions and entangled states.',
    hints: [
      'Three CNOTs are needed for a general SWAP. '
          'In |10⟩, Q1=1 and Q0=0. Step 1, CNOT(Q0→Q1), does not trigger, so the state remains |10⟩.',
      'Step 2, CNOT(Q1→Q0), gives |11⟩. Step 3, CNOT(Q0→Q1), then gives |01⟩ and completes the SWAP.',
    ],
    solutionExplanation: 'Kets are written |Q1 Q0⟩. Therefore '
        'CNOT(Q0→Q1)|10⟩=|10⟩, CNOT(Q1→Q0)|10⟩=|11⟩, and '
        'CNOT(Q0→Q1)|11⟩=|01⟩. '
        'The general SWAP identity SWAP = CNOT(0→1)·CNOT(1→0)·CNOT(0→1) '
        'works for any input, including superpositions — '
        'this is how SWAP is implemented in real quantum hardware.',
    numQubits: 2,
    initialQubitsStateString: "10",
    availableGates: [Gate.fromIdentifier(SelectedGateType.cnot)], // Only CNOTs
    canonicalSolution: CanonicalComposerSolution([
      const CanonicalCircuitStep.controlled(
        SelectedGateType.cnot,
        controlQubit: 0,
        targetQubit: 1,
      ),
      const CanonicalCircuitStep.controlled(
        SelectedGateType.cnot,
        controlQubit: 1,
        targetQubit: 0,
      ),
      const CanonicalCircuitStep.controlled(
        SelectedGateType.cnot,
        controlQubit: 0,
        targetQubit: 1,
      ),
    ]),
    validationMode: ValidationMode.unitary,
    targetUnitary: [
      [Complex.one(), Complex.zero(), Complex.zero(), Complex.zero()],
      [Complex.zero(), Complex.zero(), Complex.one(), Complex.zero()],
      [Complex.zero(), Complex.one(), Complex.zero(), Complex.zero()],
      [Complex.zero(), Complex.zero(), Complex.zero(), Complex.one()],
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.one()],
      [Complex.zero()],
      [Complex.zero()],
    ], // Target: |01> (Solution: CNOT(0,1), CNOT(1,0), CNOT(0,1))
  ),
  // H(1) + CX(0,1) + H(1)
  ComposerLevel.fromBinaryString(
    title: 'Conditional Phase Flip',
    taskDescription:
        r"From \( |00\rangle \), flip the phase of \( |11\rangle \).",
    targetStateLabel: "CZ|++⟩",
    targetStateExpression: "CZ|++⟩ = (|00⟩ + |01⟩ + |10⟩ - |11⟩)/2",
    conceptIntro:
        'Flipping only the phase of |11⟩ while leaving all other basis states unchanged '
        'is called a Controlled-Z (CZ) operation. '
        'CZ is not directly available in your toolbar, but it can be constructed from '
        'Hadamard and CNOT gates. '
        'The Hadamard gate changes the basis in which an operation acts — a technique called '
        '"basis conjugation" — which can convert a bit flip into a phase flip. '
        'This technique appears throughout Grover\'s algorithm and quantum error correction.',
    hints: [
      'First create the uniform superposition (|00⟩+|01⟩+|10⟩+|11⟩)/2 '
          'by applying H to both qubits. Now all four states have equal amplitude.',
      'To flip only |11⟩, sandwich a CNOT between H gates on one qubit: '
          'H(one qubit) → CNOT → H(same qubit). '
          'This implements CZ, which maps (|00⟩+|01⟩+|10⟩+|11⟩)/2 '
          'to (|00⟩+|01⟩+|10⟩−|11⟩)/2.',
    ],
    solutionExplanation: 'H on both qubits gives (|00⟩+|01⟩+|10⟩+|11⟩)/2. '
        'The decomposition CZ = H(tgt)·CNOT·H(tgt) then flips only |11⟩. '
        'The explicit decomposition CZ = H(Q1)·CNOT·H(Q1), applied after the uniform '
        'superposition H(Q0)·H(Q1), gives a 5-gate sequence that simplifies (H·H=I) '
        'to: H(Q0), CNOT, H(Q1) from |00⟩. '
        'Result: (|00⟩+|01⟩+|10⟩−|11⟩)/2. '
        'The CZ decomposition via H·CNOT·H is fundamental in quantum computing.',
    numQubits: 2,
    initialQubitsStateString: "00",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.y)
    ],
    solutionFinalVector: [
      [Complex(0.5, 0)], // Amplitude for |00>
      [Complex(0.5, 0)], // Amplitude for |01>
      [Complex(0.5, 0)], // Amplitude for |10>
      [Complex(-0.5, 0)], // Amplitude for |11> (phase flipped)
    ], // Target: (1/2)(|00> + |01> + |10> - |11>)
  ),
  // H(0) + X(1) + CX(0,1)
  ComposerLevel.fromBinaryString(
    title: 'Bell Ψ⁺ from |00⟩',
    taskDescription:
        r"From \( |00\rangle \), create the Bell state \( |\Psi^+\rangle = (|01\rangle + |10\rangle)/\sqrt{2} \).",
    targetStateLabel: "|Ψ⁺⟩",
    targetStateExpression: "|Ψ⁺⟩ = (|01⟩ + |10⟩)/√2",
    conceptIntro:
        'All four Bell states can be prepared from |00⟩ by adjusting what you do '
        'before or after the standard entangling circuit. '
        'Ψ⁺ = (|01⟩+|10⟩)/√2 is anti-correlated: measured in the Z basis, the two qubits are always opposite. '
        'Compare this to Φ⁺ from level 22, where both Z-basis results always agree. '
        'Think about what initial or final adjustment produces anti-correlation instead of correlation.',
    hints: [
      'To reach Ψ⁺=(|01⟩+|10⟩)/√2 from |00⟩, you need one qubit to be |1⟩ before the '
          'H+CNOT circuit. Apply X to one qubit first.',
      'X on Q1: |00⟩→|10⟩. H on Q0 gives (|10⟩+|11⟩)/√2. '
          'CNOT(Q0→Q1): |10⟩→|10⟩ (Q0=0), |11⟩→|01⟩ (Q0=1, flip Q1). '
          'Result: (|01⟩+|10⟩)/√2 = Ψ⁺.',
    ],
    solutionExplanation:
        'X on Q1 flips it to |1⟩. H on Q0 creates superposition. '
        'CNOT(Q0→Q1) entangles: (|01⟩+|10⟩)/√2 = Ψ⁺. '
        'The four Bell states and their preparation circuits are: '
        'Φ⁺: H+CNOT from |00⟩; Φ⁻: H+CNOT+Z from |00⟩; '
        'Ψ⁺: X+H+CNOT from |00⟩; Ψ⁻: X+H+CNOT+Z from |00⟩.',
    numQubits: 2,
    initialQubitsStateString: "00",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.y),
      Gate.fromIdentifier(SelectedGateType.cnot)
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex(sqrt1_2, 0)],
      [Complex(sqrt1_2, 0)],
      [Complex.zero()],
    ], // Target: (1/sqrt(2))|01> + (1/sqrt(2))|10> (Psi+ Bell state)
  ),
  // X(1) + H(0) + CX(0,1) + Z(0)
  ComposerLevel.fromBinaryString(
    // multiple solutions, for example H(0) + CX(0,1) + H(0) + H(1)
    title: 'Bell Φ⁻ from |10⟩',
    taskDescription:
        r"From \( |10\rangle \), create the Bell state \( |\Phi^-\rangle = (|00\rangle - |11\rangle)/\sqrt{2} \).",
    targetStateLabel: "|Φ⁻⟩",
    targetStateExpression: "|Φ⁻⟩ = (|00⟩ - |11⟩)/√2",
    conceptIntro:
        'H|1⟩ = (|0⟩−|1⟩)/√2 = |−⟩ — when applied to a qubit that is already |1⟩, '
        'the Hadamard gate produces a superposition with a built-in minus sign. '
        'This negative sign in the initial superposition propagates differently through '
        'subsequent gates than the positive superposition H|0⟩ produces. '
        'Compare the starting state here to level 22 — notice what is different and reason '
        'about whether a simpler or different circuit is possible.',
    hints: [
      'From |10⟩, Q1=1 (bottom row). H on Q1 maps |1⟩ → (|0⟩−|1⟩)/√2 — '
          'note the minus sign! The state is now (|00⟩−|10⟩)/√2.',
      'CNOT(Q1→Q0) on (|00⟩−|10⟩)/√2: in the |10⟩ term Q1=1 (control), so Q0 flips 0→1 → |11⟩. '
          'Result: (|00⟩−|11⟩)/√2 = Φ⁻. '
          'Only two gates needed — the minus sign from H|1⟩ does the job.',
    ],
    solutionExplanation:
        'H on Q1 (which is |1⟩, the bottom qubit) gives (|0⟩−|1⟩)/√2. '
        'State: (|00⟩−|10⟩)/√2. '
        'CNOT(Q1→Q0): in |10⟩, Q1=1 (control) flips Q0 0→1 → |11⟩. Result: (|00⟩−|11⟩)/√2 = Φ⁻. '
        'Two solutions exist: H(Q1)+CNOT(Q1→Q0) in 2 gates, or X(Q1)+H(Q0)+CNOT(Q0→Q1)+Z(Q0) in 4 gates. '
        'The initial qubit state — |0⟩ or |1⟩ — determines the sign of the superposition after H.',
    numQubits: 2,
    initialQubitsStateString: "10",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.z)
    ],
    solutionFinalVector: [
      [Complex(sqrt1_2, 0)],
      [Complex.zero()],
      [Complex.zero()],
      [Complex(-sqrt1_2, 0)],
    ], // Target: (1/sqrt(2))|00> - (1/sqrt(2))|11>
    // Solution: X on Q0, H on Q0, CNOT(0,1), Z on Q0. Or simpler: H on Q1, CNOT(0,1), Z on Q1, X on Q0
  ),
  // (CNOT(0,1)) + CNOT(1,0) + CNOT(0,1)
  ComposerLevel.fromBinaryString(
    title: 'Complete the SWAP',
    taskDescription:
        r"This circuit is pre-configured with the first CNOT of a qubit swap. Complete the swap of qubits 0 and 1, so \( |01\rangle \) becomes \( |10\rangle \).",
    targetStateExpression: "|10⟩",
    conceptIntro:
        'A SWAP gate exchanges the states of two qubits and can be built from CNOT gates alone '
        '(as you discovered in level 28). Here the first CNOT of the decomposition is already pre-inserted. '
        'Your task is to complete the SWAP by adding only the remaining gates. '
        'Think back to the full SWAP decomposition you worked out before and identify '
        'which steps are still needed to finish the exchange.',
    hints: [
      'In the ket |01⟩, Q0 is the right-hand bit, so Q0=1 and Q1=0. '
          'The pre-inserted CNOT(Q0→Q1) therefore DOES trigger and flips Q1: 0→1 → |11⟩.',
      'From |11⟩, add CNOT(Q1→Q0): Q1=1 triggers, flipping Q0: 1→0 → |10⟩. '
          'That is the target — just one gate to add.',
    ],
    solutionExplanation: 'In |01⟩, Q0 is the rightmost bit, so Q0=1 and Q1=0. '
        'Pre-inserted CNOT(Q0→Q1): Q0=1 triggers, flipping Q1: 0→1 → |11⟩. '
        'CNOT(Q1→Q0): Q1=1 triggers, flipping Q0: 1→0 → |10⟩. Done. '
        'The third CNOT of the full decomposition would be a no-op here (Q0=0 after the second step), '
        'so only one gate needs to be added.',
    numQubits: 2,
    initialQubitsStateString: "01",
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertDoublePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.cnot), 0, 1, 0,
          isDeletable: false);
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.y),
      Gate.fromIdentifier(SelectedGateType.z)
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
      [Complex.zero()],
    ], // Target: |10⟩ — Solution: add CNOT(Q1→Q0) after the pre-inserted CNOT(Q0→Q1)
  ),
  // CNOT(2,0) + CNOT(2,1)
  ComposerLevel.fromBinaryString(
    title: 'Long-Range CNOT',
    taskDescription:
        r"From \( |001\rangle \), transform the state to \( |101\rangle \).",
    targetStateExpression: "|101⟩",
    conceptIntro: 'In a 3-qubit register CNOT can connect any two qubits — '
        'they do not need to be adjacent. '
        'Here Q0=1 is the only available control. '
        'Using it to flip Q2 (skipping Q1 entirely) is called a "long-range" CNOT. '
        'On real hardware non-adjacent CNOTs are compiled into a sequence of '
        'adjacent gates, but logically they work the same way.',
    hints: [
      'In |001⟩: Q2=0, Q1=0, Q0=1. Only Q0 is |1⟩ and can serve as a control. '
          'Which qubit needs to flip to reach |101⟩?',
      'Q2 must flip from 0→1. Use CNOT with Q0 as control and Q2 as target. '
          'Q0=1 → flip Q2: 0→1 → |101⟩. One gate is enough.',
    ],
    solutionExplanation: 'CNOT(Q0→Q2)|001⟩ = |101⟩. '
        'Q0=1 is the control; Q2 flips: 0→1. Q1 is untouched. '
        'In the 8-entry state vector, |101⟩ is index 5. '
        'This long-range CNOT is the basic building block for '
        'multi-qubit fan-out and quantum error-correction circuits.',
    numQubits: 3,
    initialQubitsStateString: "001",
    availableGates: [Gate.fromIdentifier(SelectedGateType.cnot)],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()], // Amplitude for |101>
      [Complex.zero()],
      [Complex.zero()],
    ], // Target: |101>
  ),
  // TODO(video): Existing solution video was recorded for the previous |010⟩
  // version of this challenge and needs a future update to the |100⟩ fan-out model.
  // CX from the qubit that starts as |1⟩ to each |0⟩ target.
  ComposerLevel.fromBinaryString(
    title: 'CNOT Fan-Out',
    taskDescription:
        r"Transform \( |100\rangle \) to \( |111\rangle \) using only CNOT fan-out from the existing 1.",
    targetStateExpression: "|111⟩",
    conceptIntro:
        'CNOT can fan out one classical |1⟩ value from a control qubit into multiple |0⟩ targets. '
        'Note: this copying only works for classical basis states — '
        'for superpositions, CNOT creates entanglement instead of copying. '
        'Here one qubit already holds the control value |1⟩. Use that same control twice so both other qubits become |1⟩.',
    hints: [
      'In |100⟩, one qubit is already |1⟩. The other two qubits are |0⟩ targets.',
      'Use the qubit that starts as |1⟩ as the control for two separate CNOTs.',
      'First fan out to one |0⟩ target, giving |110⟩. Then fan out to the remaining |0⟩ target, giving |111⟩.',
    ],
    solutionExplanation: 'Use the qubit that starts as |1⟩ as the control. '
        'The first CNOT flips one |0⟩ target, so |100⟩ becomes |110⟩. '
        'The second CNOT reuses the same control and flips the remaining |0⟩ target, giving |111⟩. '
        'This is fan-out: one classical control value is used to conditionally update multiple targets.',
    numQubits: 3,
    initialQubitsStateString: "100",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ], // Target: |111>
  ),
  // X(0)
  ComposerLevel.fromBinaryString(
    title: 'GHZ State Manipulation',
    taskDescription:
        r"This circuit is pre-configured to the GHZ state \( (|000\rangle + |111\rangle)/\sqrt{2} \). Transform this state to \( (|001\rangle + |110\rangle)/\sqrt{2} \).",
    targetStateLabel: "X-target GHZ",
    targetStateExpression: "(|001⟩ + |110⟩)/√2",
    conceptIntro:
        'The GHZ (Greenberger–Horne–Zeilinger) state (|000⟩+|111⟩)/√2 is '
        'maximally entangled across all three qubits. '
        'Because the state is one superposition, an operation on a single qubit acts on '
        'that qubit\'s part of every term at once; it does not reach the other qubits. '
        'Measured in the Z basis, the three qubits always agree. '
        'Compare the target state term by term with the GHZ state: identify which bit position '
        'has changed in each term, and reason about which single-qubit operation causes that change.',
    hints: [
      'The GHZ state has exactly two terms: |000⟩ and |111⟩. '
          'The target (|001⟩+|110⟩)/√2 also has two terms, '
          'differing from the original in exactly one bit position per term.',
      'X on any single qubit flips that bit in both |000⟩ and |111⟩. '
          'Find the qubit position where "000"→"001" and "111"→"110" — '
          'the rightmost bit in the ket string changes, which is Q0 (top row in the circuit).',
    ],
    solutionExplanation: 'X on Q0 (top row): |000⟩→|001⟩ and |111⟩→|110⟩. '
        'Result: (|001⟩+|110⟩)/√2. '
        'This demonstrates the all-or-nothing nature of GHZ entanglement: '
        'a single local X on Q0 flips the rightmost bit in every term simultaneously. '
        'GHZ states are used in quantum secret sharing and quantum communication protocols.',
    numQubits: 3,
    initialQubitsStateString: "000", // Base for pre-inserted gates
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
      circuit.insertDoublePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.cnot), 1, 1, 0,
          isDeletable: false);
      circuit.insertDoublePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.cnot), 2, 2, 1,
          isDeletable: false);
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.y)
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex(sqrt1_2, 0)],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex(sqrt1_2, 0)],
      [Complex.zero()],
    ], // Target: (1/sqrt(2))(|001> + |110>)
    // Solution: X on Q0
  ),
  // H(0) + H(1)
  ComposerLevel.fromBinaryString(
    title: 'Uniform 2-Qubit Superposition',
    taskDescription:
        r"From \( |00\rangle \), create a uniform superposition of all possible 2-qubit states: \( (|00\rangle + |01\rangle + |10\rangle + |11\rangle)/2 \).",
    targetStateLabel: "|++⟩",
    targetStateExpression: "|++⟩ = (|00⟩ + |01⟩ + |10⟩ + |11⟩)/2",
    conceptIntro:
        'A uniform superposition over all 2ⁿ basis states gives each state equal amplitude '
        'and equal measurement probability 1/2ⁿ. '
        'For n=2, the target (|00⟩+|01⟩+|10⟩+|11⟩)/2 spans all four basis states at once. '
        'This "quantum parallelism" initialisation is the first step in Grover\'s search '
        'and the quantum Fourier transform. '
        'Think about how to independently prepare each qubit in superposition '
        'so their combined state covers every basis string equally.',
    hints: [
      'H on one qubit creates superposition over 2 states. '
          'What happens when you apply H to both qubits independently?',
      'H on Q0 gives (|00⟩+|10⟩)/√2 (Q1 stays |0⟩). '
          'Then H on Q1 spreads each term: |x0⟩ → (|x0⟩+|x1⟩)/√2. '
          'All four basis states get amplitude 1/2. The order doesn\'t matter.',
    ],
    solutionExplanation:
        'H on Q0 then H on Q1 (or vice versa — they commute on different qubits). '
        'H⊗H|00⟩ = (|0⟩+|1⟩)/√2 ⊗ (|0⟩+|1⟩)/√2 = (|00⟩+|01⟩+|10⟩+|11⟩)/2. '
        'Each state has probability |1/2|² = 1/4. '
        'In general, n Hadamards on |0…0⟩ create a uniform superposition '
        'over all 2ⁿ bit strings — the starting state for most quantum search algorithms.',
    numQubits: 2,
    initialQubitsStateString: "00",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.t),
      Gate.fromIdentifier(SelectedGateType.s)
    ], // Only Hadamard needed
    solutionFinalVector: [
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
    ], // Target: (1/2)(|00>+|01>+|10>+|11>)
    // Solution (for your internal reference): H on Q0, H on Q1
  ),
  // X(0) + H(0) + CX(0,1) + CX(1,2) + Z(2)
  ComposerLevel.fromBinaryString(
    title: 'GHZ State with Phase',
    taskDescription:
        r"From \( |001\rangle \), transform the state to \( (|000\rangle - |111\rangle)/\sqrt{2} \).",
    targetStateLabel: "GHZ⁻",
    targetStateExpression: "GHZ⁻ = (|000⟩ - |111⟩)/√2",
    conceptIntro:
        'The GHZ state (|000⟩+|111⟩)/√2 is a maximally entangled 3-qubit state. '
        'Building it requires creating a single-qubit superposition and then spreading '
        'the entanglement step by step to the remaining qubits. '
        'The target (|000⟩−|111⟩)/√2 is the "anti-GHZ" state — orthogonal to GHZ '
        'and used in quantum error correction. '
        'It differs from GHZ only by a relative sign between the two terms. '
        'Think about how to construct the GHZ state first, then how to introduce that sign change.',
    hints: [
      'First undo the |1⟩ in the initial state with X. '
          'Then build GHZ: H on one qubit to create superposition, '
          'followed by two CNOTs in a chain to spread entanglement to all three qubits.',
      'X→H(one qubit)→CNOT(Q0→Q1)→CNOT(Q1→Q2) gives (|000⟩+|111⟩)/√2. '
          'Now add Z on any qubit to flip the |111⟩ sign — '
          'all three qubits are |1⟩ in that term, so Z on any of them works.',
    ],
    solutionExplanation: 'X clears the initial |1⟩. '
        'H creates superposition on one qubit. '
        'CNOT(Q0→Q1) then CNOT(Q1→Q2) cascade the entanglement: (|000⟩+|111⟩)/√2. '
        'Z on any qubit flips the sign of |111⟩ → (|000⟩−|111⟩)/√2. '
        'This "GHZ with a phase" state is one of the 8 maximally-entangled 3-qubit states. '
        'GHZ-class states form a complete, maximally-entangled basis for 3-qubit Hilbert '
        'space and appear in quantum secret sharing and quantum communication protocols.',
    numQubits: 3,
    initialQubitsStateString: "001",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.y),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.ccnot),
      Gate.fromIdentifier(SelectedGateType.s),
      Gate.fromIdentifier(SelectedGateType.t)
    ],
    solutionFinalVector: [
      [Complex(sqrt1_2, 0)], // Index 0: |000>
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex(-sqrt1_2, 0)], // Index 7: |111>
    ], // Target: (1/sqrt(2))(|000> - |111>)
    // Solution:
    // 1. X on Q0 (to get |000>)
    // 2. H on Q0
    // 3. CNOT (Q0 control, Q1 target)
    // 4. CNOT (Q1 control, Q2 target) - This sequence creates GHZ from |000>
    // 5. Z on Q2 (to apply the minus phase to |111> component)
  ),

  // H(0) + H(1) + CZ(0,1) (or CZ(1,0)) - double solution
  // This level introduces the concept of a Controlled-Z gate's effect,
  // which is key to Quantum Phase Estimation and Shor's algorithm.
  ComposerLevel.fromBinaryString(
    title: 'CZ Gate — Controlled Phase',
    taskDescription:
        r"This is about Conditional Phase Shift (Shor's Principle Hint). From \( |00\rangle \), create a uniform superposition where the \( |11\rangle \) component has its phase flipped to \(-1\). The target state is \( (|00\rangle + |01\rangle + |10\rangle - |11\rangle)/2 \).",
    targetStateLabel: "CZ|++⟩",
    targetStateExpression: "CZ|++⟩ = (|00⟩ + |01⟩ + |10⟩ - |11⟩)/2",
    conceptIntro:
        'The Controlled-Z (CZ) gate applies a phase of −1 to |11⟩ and '
        'leaves all other basis states unchanged. '
        'Unlike CNOT which changes bit values, CZ only changes phases — '
        'it is a "phase oracle". '
        'CZ is symmetric: CZ(Q0,Q1) = CZ(Q1,Q0). '
        'Conditional phase shifts like CZ are central to '
        'Shor\'s algorithm and quantum phase estimation.',
    hints: [
      'First create the uniform superposition (|00⟩+|01⟩+|10⟩+|11⟩)/2 '
          'by applying H to both qubits.',
      'Then apply CZ directly — it flips only the |11⟩ phase. '
          'CZ is symmetric, so either qubit can be listed as control. '
          'Compare with level 29: the same target state was reached via H·CNOT·H '
          'because CZ = H(tgt)·CNOT·H(tgt).',
    ],
    solutionExplanation: 'H⊗H gives (|00⟩+|01⟩+|10⟩+|11⟩)/2. '
        'CZ flips the phase of |11⟩: (|00⟩+|01⟩+|10⟩−|11⟩)/2. '
        'CZ is self-inverse (CZ²=I) and symmetric. '
        'This is the same target state as level 29, reached in fewer gates '
        'because CZ is available here directly. '
        'In Shor\'s algorithm, repeated controlled phase shifts accumulate phase '
        'information that the QFT then converts into a period.',
    numQubits: 2,
    initialQubitsStateString: "00",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cz),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.t),
      Gate.fromIdentifier(SelectedGateType.y)
    ],
    canonicalSolution: CanonicalComposerSolution([
      const CanonicalCircuitStep.single(
        SelectedGateType.hadamard,
        targetQubit: 0,
      ),
      const CanonicalCircuitStep.single(
        SelectedGateType.hadamard,
        targetQubit: 1,
      ),
      const CanonicalCircuitStep.controlled(
        SelectedGateType.cz,
        controlQubit: 0,
        targetQubit: 1,
      ),
    ]),
    solutionFinalVector: [
      [Complex(0.5, 0)], // Amplitude for |00>
      [Complex(0.5, 0)], // Amplitude for |01>
      [Complex(0.5, 0)], // Amplitude for |10>
      [Complex(-0.5, 0)], // Amplitude for |11> (phase flipped)
    ], // Target: (1/2)(|00> + |01> + |10> - |11>)
    // Solution:
    // 1. Hadamard (H) on Qubit 0
    // 2. Hadamard (H) on Qubit 1
    //    (At this point, state is 1/2(|00> + |01> + |10> + |11>))
    // 3. Apply the Controlled-Z (CZ) gate.
    //    CZ can be decomposed into: H on Qubit 1, CNOT (Qubit 0 control, Qubit 1 target), H on Qubit 1.
    //    So, the sequence would be: H_0, H_1, H_1, CNOT_{01}, H_1.
  ),

  // (H(0) + H(1) + CZ(0,1)) + CZ(0,1) + H(0) + H(1)
  ComposerLevel.fromBinaryString(
    title: 'Uncomputing CZ Entanglement',
    taskDescription:
        r"This circuit is pre-configured to an entangled state where the \( |11\rangle \) component has a negative phase. Your task is to transform this state back to \( |00\rangle \).",
    targetStateExpression: "|00⟩",
    conceptIntro:
        'The pre-inserted H→H→CZ sequence has created the state (|00⟩+|01⟩+|10⟩−|11⟩)/2. '
        'To return to |00⟩, you must reverse the pre-inserted circuit. '
        'All three gates used are self-inverse, so each gate is its own undo operation. '
        'Apply the reversal principle: the undo of a sequence A→B→C is C→B→A — '
        'the same gates in the opposite order. '
        'Uncomputation of phase-entangled states is a key subroutine in Grover\'s oracle circuits.',
    hints: [
      'The pre-inserted H→H→CZ created the state with negative |11⟩ phase. '
          'To undo it, apply CZ first (it is self-inverse), then H on both qubits.',
      'CZ on (|00⟩+|01⟩+|10⟩−|11⟩)/2 restores the uniform superposition '
          '(|00⟩+|01⟩+|10⟩+|11⟩)/2. '
          'Then H on Q0 and H on Q1 collapse it back to |00⟩.',
    ],
    solutionExplanation:
        'CZ removes the −1 phase on |11⟩: → (|00⟩+|01⟩+|10⟩+|11⟩)/2. '
        'H on Q0: collapses the Q0 superposition. '
        'H on Q1: collapses the Q1 superposition. Final: |00⟩. '
        'Alternatively, use H·CNOT·H as the CZ decomposition, giving the same result. '
        'Total circuit: pre-inserted (H,H,CZ) + added (CZ,H,H) = identity.',
    numQubits: 2,
    initialQubitsStateString: "00", // Base for pre-inserted gates
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 1, 1,
          isDeletable: false);
      circuit.insertDoublePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.cz), 2, 1, 0,
          isDeletable: false);
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.cz)
    ], // Provide gates for reversal
    solutionFinalVector: [
      [Complex.one()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
    ], // Target: |00>
    // Solution (for your internal reference):
    // Apply the same CZ decomposition sequence again (H_1, CNOT_01, H_1)
    // Then apply H_0, H_1 to return to |00>
    // Total solution: H_1, CNOT_01, H_1, H_0, H_1 (5 gates)
  ),

  ComposerLevel.fromBinaryString(
    title: 'Rx Rotation Gate',
    taskDescription:
        r"Transform the initial state \( |0\rangle \) to \( Rx(\pi/2)|0\rangle = (|0\rangle - i|1\rangle)/\sqrt{2} \). This can be achieved with a single rotation gate.",
    targetStateLabel: "Rx(π/2)|0⟩",
    targetStateExpression: "Rx(π/2)|0⟩ = (|0⟩ - i|1⟩)/√2",
    conceptIntro:
        'Rotation gates rotate a qubit around a Bloch sphere axis by a specific angle θ. '
        'Rx(θ) rotates around the X-axis: Rx(θ)|0⟩ = cos(θ/2)|0⟩ − i·sin(θ/2)|1⟩. '
        'Ry(θ) rotates around the Y-axis: Ry(θ)|0⟩ = cos(θ/2)|0⟩ + sin(θ/2)|1⟩. '
        'The key difference: Rx introduces an imaginary phase factor on |1⟩, '
        'while Ry keeps all amplitudes real. '
        'Examine the target state — pay attention to both magnitudes and any imaginary components '
        'to identify the correct axis and angle.',
    hints: [
      'Both Rx(π/2) and Ry(π/2) produce equatorial states. '
          'Look at the target amplitudes: the |1⟩ component has a specific sign and phase.',
      'The target has amplitude 1/√2 on |0⟩ and −i/√2 on |1⟩. '
          'Rx(π/2)|0⟩ = cos(π/4)|0⟩ − i·sin(π/4)|1⟩ = (|0⟩−i|1⟩)/√2. '
          'That matches — use Rx(π/2).',
    ],
    solutionExplanation: 'Rx(π/2)|0⟩ = (|0⟩−i|1⟩)/√2. '
        'The amplitude on |1⟩ is −i/√2, giving probability |−i/√2|²=1/2 — '
        'the same measurement probability as |+⟩, but not the same quantum state because the phase of |1⟩ differs. '
        'Rx, Ry, Rz together can represent any single-qubit unitary. '
        'This is the Euler angle decomposition, fundamental to variational quantum circuits.',
    numQubits: 1,
    initialQubitsStateString: "0",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.rx, angle: math.pi / 2),
      Gate.fromIdentifier(SelectedGateType.ry, angle: math.pi / 2)
    ],
    solutionFinalVector: [
      [Complex(sqrt1_2, 0)],
      [Complex(0, -sqrt1_2)],
    ], // Target: Rx(π/2)|0⟩ = (|0⟩ - i|1⟩)/√2
  ),
  ComposerLevel.fromBinaryString(
    title: 'Ry Rotation Gate',
    taskDescription:
        r"Rotate the initial state \( |0\rangle \) to a new state on the equatorial plane of the Bloch sphere. Try to find the correct rotation.",
    targetStateLabel: "|+⟩",
    targetStateExpression: "|+⟩ = (|0⟩ + |1⟩)/√2",
    conceptIntro: 'Ry(θ) rotates around the Y-axis of the Bloch sphere: '
        'Ry(θ)|0⟩ = cos(θ/2)|0⟩ + sin(θ/2)|1⟩. '
        'Unlike Rx, the Y-axis rotation keeps all amplitudes real — no imaginary phase on |1⟩. '
        'The target state has specific real amplitudes on both |0⟩ and |1⟩ — '
        'use the Ry formula to work out which angle θ produces equal magnitudes with no imaginary part.',
    hints: [
      'Compare the two available gates: Rx(π/4) and Ry(π/2). '
          'The target has both amplitudes real and equal — no imaginary part.',
      'Ry(θ)|0⟩ = cos(θ/2)|0⟩ + sin(θ/2)|1⟩. '
          'For equal real amplitudes, cos(θ/2) = sin(θ/2), so θ/2 = π/4, θ = π/2. '
          'Use Ry(π/2).',
    ],
    solutionExplanation:
        'Ry(π/2)|0⟩ = cos(π/4)|0⟩ + sin(π/4)|1⟩ = (|0⟩+|1⟩)/√2. '
        'Both amplitudes are real 1/√2 — no phase on |1⟩. '
        'Compare with level 40: Rx(π/2)|0⟩ = (|0⟩−i|1⟩)/√2 has a phase. '
        'Ry and Rx reach different equatorial points despite equal measurement probabilities.',
    numQubits: 1,
    initialQubitsStateString: "0",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.rx, angle: math.pi / 4),
      Gate.fromIdentifier(SelectedGateType.ry, angle: math.pi / 2)
    ],
    solutionFinalVector: [
      [Complex(sqrt1_2, 0)],
      [Complex(sqrt1_2, 0)],
    ], // Target: (1/sqrt(2))(|0> + i|1>)
  ),
  ComposerLevel.fromBinaryString(
    title: 'Rz — Phase Rotation',
    taskDescription:
        r"Starting from \( |+\rangle \), use Rz to create the physical state \( |+i\rangle \).",
    targetStateLabel: "|+i⟩",
    targetStateExpression: "|+i⟩ = (|0⟩ + i|1⟩)/√2",
    conceptIntro:
        'Rz(θ) rotates around the Z-axis: Rz(θ)|0⟩ = e^(−iθ/2)|0⟩ and Rz(θ)|1⟩ = e^(iθ/2)|1⟩. '
        'On a superposition, those opposite factors change the relative phase between amplitudes. '
        'On a basis state alone, the same formula contributes only an unobservable global phase. '
        'Z, S, and T are all special cases of Rz: '
        'Z = Rz(π), S = Rz(π/2), T = Rz(π/4), up to global phase.',
    hints: [
      'The fixed H gate has prepared |+⟩, so both amplitudes are present.',
      'Rz(π/2)|+⟩ = e^(−iπ/4)(|0⟩+i|1⟩)/√2. '
          'Ignore the common factor e^(−iπ/4): the physical state is |+i⟩.',
    ],
    solutionExplanation: 'Rz(π/2)|+⟩ = e^(−iπ/4)(|0⟩+i|1⟩)/√2. '
        'The common factor e^(−iπ/4) is global phase, so the result is physically |+i⟩. '
        'The relative phase of +i between the two amplitudes is what moves the Bloch vector.',
    numQubits: 1,
    initialQubitsStateString: "0",
    preInsertedGates: (circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.rz, angle: math.pi / 2),
      Gate.fromIdentifier(SelectedGateType.ry)
    ],
    canonicalSolution: CanonicalComposerSolution([
      const CanonicalCircuitStep.single(
        SelectedGateType.rz,
        targetQubit: 0,
        angle: math.pi / 2,
      ),
    ]),
    solutionFinalVector: [
      [Complex(sqrt1_2, 0)],
      [Complex(0, sqrt1_2)],
    ],
    validationMode: ValidationMode.physicalState,
  ),
  ComposerLevel.fromBinaryString(
    title: 'Inverse Rotation',
    taskDescription:
        r"You start with a pre-configured superposition. Use a rotation gate to return to the \( |0\rangle \) state.",
    targetStateExpression: "|0⟩",
    conceptIntro:
        'Every rotation gate has an inverse: Rx(−θ) = Rx(θ)†, Ry(−θ) = Ry(θ)†, Rz(−θ) = Rz(θ)†. '
        'Applying a rotation followed by its inverse cancels to the identity: R(θ)·R(−θ) = I. '
        'The pre-inserted Ry(π/2) has rotated the state away from |0⟩. '
        'Uncomputing rotations this way is central to quantum circuit optimization '
        'and ancilla qubit reset.',
    hints: [
      'The pre-inserted Ry(π/2) produced (|0⟩+|1⟩)/√2. '
          'You need to undo this rotation to return to |0⟩.',
      'The inverse of Ry(θ) is Ry(−θ). '
          'Apply Ry(−π/2): Ry(−π/2)·Ry(π/2)|0⟩ = Ry(0)|0⟩ = |0⟩. '
          'The negative-angle gate is in your toolbar.',
    ],
    solutionExplanation: 'Ry(π/2)|0⟩ = (|0⟩+|1⟩)/√2 (pre-inserted). '
        'Ry(−π/2) reverses the rotation: '
        'Ry(−π/2)·(|0⟩+|1⟩)/√2 = |0⟩. '
        'Net rotation angle: π/2 + (−π/2) = 0. '
        'This cancellation principle generalises: for any rotation angle θ, '
        'applying Ry(θ) then Ry(−θ) is a no-op.',
    numQubits: 1,
    initialQubitsStateString: "0",
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.ry, angle: math.pi / 2), 0, 0,
          isDeletable: false);
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.ry, angle: -math.pi / 2),
      Gate.fromIdentifier(SelectedGateType.hadamard)
    ],
    canonicalSolution: CanonicalComposerSolution([
      const CanonicalCircuitStep.single(
        SelectedGateType.ry,
        targetQubit: 0,
        angle: -math.pi / 2,
      ),
    ]),
    solutionFinalVector: [
      [Complex.one()],
      [Complex.zero()],
    ], // Target: |0>
  ),
  ComposerLevel.fromBinaryString(
    title: 'Composing Rx and Ry',
    taskDescription:
        r"Combine two different rotation gates to get a specific final state. The first rotation is given.",
    targetStateLabel: "Complex equator state",
    targetStateExpression: "((1+i)/2)|0⟩ + ((1-i)/2)|1⟩",
    conceptIntro:
        'Combining rotations around different axes creates states unreachable by either axis alone. '
        'The Bloch sphere shows why: a single axis can only reach a circle of states, '
        'but two axes together can reach any point. '
        'This is the basis of the Euler angle decomposition: '
        'any single-qubit gate U = Rz(α)·Ry(β)·Rz(γ) — '
        'a universal building block for variational quantum circuits.',
    hints: [
      'The pre-inserted Rx(π/2) has produced (|0⟩−i|1⟩)/√2. '
          'The target [0.5+0.5i, 0.5−0.5i] has equal-magnitude amplitudes '
          'with a specific mix of real and imaginary parts.',
      'Apply Ry(π/2) after the pre-inserted Rx(π/2). '
          'The Y-rotation mixes the real and imaginary parts from the Rx result, '
          'yielding exactly [0.5+0.5i, 0.5−0.5i].',
    ],
    solutionExplanation: 'Rx(π/2)|0⟩ = (|0⟩−i|1⟩)/√2. '
        'Ry(π/2) on (|0⟩−i|1⟩)/√2: the Y-rotation mixes components, '
        'giving [0.5+0.5i, 0.5−0.5i]. '
        'Each amplitude has magnitude 1/√2 (50/50 measurement probability), '
        'but the Bloch sphere point and relative phase differ from any single-axis result. '
        'This is the power of multi-axis composition.',
    numQubits: 1,
    initialQubitsStateString: "0",
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.rx, angle: math.pi / 2), 0, 0,
          isDeletable: false);
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.ry, angle: math.pi / 2),
      Gate.fromIdentifier(SelectedGateType.ry, angle: math.pi / 4),
      Gate.fromIdentifier(SelectedGateType.ry, angle: math.pi / 8)
    ],
    solutionFinalVector: [
      [Complex(0.5, 0.5)],
      [Complex(0.5, -0.5)],
    ], // Target: a state on the Bloch sphere
  ),
  ComposerLevel.fromBinaryString(
    title: 'Rz on an Entangled State',
    taskDescription:
        r"Use a rotation gate to apply a very specific phase shift on a multi-qubit state. The initial state is a superposition.",
    targetStateLabel: "Phased Bell pair",
    targetStateExpression: "(e^{-iπ/8}/√2)|00⟩ + (e^{iπ/8}/√2)|11⟩",
    conceptIntro:
        'Rotation gates can be applied to individual qubits of an entangled state. '
        'Rz(θ) on Q0 of Φ⁺=(|00⟩+|11⟩)/√2 adds e^(−iθ/2) when Q0=0 '
        'and e^(iθ/2) when Q0=1 — introducing a relative phase between the two entangled terms. '
        'This is a local Z-axis phase rotation on one qubit of an entangled pair, preserving entanglement while changing the pair\'s relative phase.',
    hints: [
      'The pre-inserted H+CNOT created Φ⁺=(|00⟩+|11⟩)/√2. '
          'Rz(θ) on Q0 adds phase e^(−iθ/2) to the |00⟩ component '
          'and e^(iθ/2) to the |11⟩ component.',
      'Target: |00⟩ gets phase e^(−iπ/8) and |11⟩ gets e^(iπ/8). '
          'So e^(iθ/2) = e^(iπ/8) → θ/2 = π/8 → θ = π/4. '
          'Apply Rz(π/4) on Q0.',
    ],
    solutionExplanation: 'Rz(π/4) on Q0 applied to Φ⁺=(|00⟩+|11⟩)/√2: '
        '|00⟩ → e^(−iπ/8)|00⟩, |11⟩ → e^(iπ/8)|11⟩. '
        'Result: (e^(−iπ/8)|00⟩ + e^(iπ/8)|11⟩)/√2 — a "phased Bell state". '
        'The entanglement is preserved but a relative phase π/4 has been introduced. '
        'In quantum phase estimation, repeated Rz rotations accumulate phase '
        'that encodes eigenvalue information.',
    numQubits: 2,
    initialQubitsStateString: "00",
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
      circuit.insertDoublePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.cnot), 1, 1, 0,
          isDeletable: false);
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.rz, angle: math.pi / 2),
      Gate.fromIdentifier(SelectedGateType.rz, angle: math.pi / 4),
      Gate.fromIdentifier(SelectedGateType.y),
      Gate.fromIdentifier(SelectedGateType.x)
    ],
    solutionFinalVector: [
      [
        Complex(
            sqrt1_2 * math.cos(math.pi / 8), -sqrt1_2 * math.sin(math.pi / 8))
      ],
      [Complex.zero()],
      [Complex.zero()],
      [
        Complex(
            sqrt1_2 * math.cos(math.pi / 8), sqrt1_2 * math.sin(math.pi / 8))
      ],
    ], // Target: (1/sqrt(2))|00> + (e^(i*pi/4)/sqrt(2))|11>
  ),
  ComposerLevel.fromBinaryString(
    title: 'Precise Relative-Phase State',
    taskDescription:
        r"Use rotations around two axes to prepare \( (\sqrt{3}|0\rangle+i|1\rangle)/2 \).",
    targetStateLabel: "Unequal amplitudes + relative phase",
    targetStateExpression: "(√3|0⟩ + i|1⟩)/2",
    conceptIntro:
        'A general single-qubit state needs both a balance between |0⟩ and |1⟩ and a relative phase. '
        'First use a Y rotation to set the unequal magnitudes, then a Z rotation to turn the '
        '|1⟩ amplitude a quarter-turn relative to |0⟩. Any common phase on both amplitudes '
        'is global phase: it only changes the vector representation, not the physical target.',
    hints: [
      'Ry(π/3)|0⟩ = (√3/2)|0⟩ + (1/2)|1⟩.',
      'Then Rz(π/2) adds a relative phase of i. The simulator may display a common '
          'factor e^(−iπ/4); that global phase represents the same physical state.',
    ],
    solutionExplanation:
        'Ry(π/3) sets the amplitudes to √3/2 and 1/2. Rz(π/2) then gives their '
        'relative phase a quarter-turn, producing a vector globally equivalent to '
        '(√3|0⟩+i|1⟩)/2. The unequal probabilities and the relative phase both describe '
        'the physical Bloch-sphere point; a common phase multiplying both entries does not.',
    numQubits: 1,
    initialQubitsStateString: "0",
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.rx, angle: math.pi / 2),
      Gate.fromIdentifier(SelectedGateType.ry, angle: math.pi / 3),
      Gate.fromIdentifier(SelectedGateType.rz, angle: math.pi / 2)
    ],
    solutionFinalVector: [
      [Complex(math.sqrt(3) / 2, 0)],
      [Complex(0, 0.5)],
    ],
    validationMode: ValidationMode.physicalState,
  ),

  // ── Concept Checks (MCQ) ──────────────────────────────────────────────────
  // Index 46 — Level 47
  McqLevel(
    title: 'What is Superposition?',
    taskDescription: 'A qubit in superposition is...',
    conceptIntro: 'You have applied the Hadamard gate many times. '
        'Let\'s check the concept behind it.\n\n'
        'Classical bits are always exactly 0 or 1. '
        'Qubits can exist in a combination of both states at once — '
        'described by complex probability amplitudes — until they are measured.',
    options: [
      'Always |0⟩ when measured',
      'In both |0⟩ and |1⟩ simultaneously — collapsing to one upon measurement with some probability',
      'A qubit permanently stuck between two classical values',
      'The same as a classical bit that is randomly 0 or 1',
    ],
    correctOptionIndex: 1,
    hints: [
      'Think about what makes quantum computing fundamentally different from classical computing.',
      'A qubit carries a complex amplitude for |0⟩ and a separate amplitude for |1⟩ — '
          'both are "real" until measurement forces a definite outcome.',
      'A random classical bit is determined before you look at it; '
          'a superposed qubit is genuinely in both states until you measure — '
          'that is why option 4 is wrong.',
    ],
    solutionExplanation:
        'Superposition means the qubit has a probability amplitude for each basis state. '
        'The Born rule says the probability of each outcome equals the squared magnitude '
        'of its amplitude. Only measurement collapses the superposition — '
        'before that, the qubit is truly in both states at once.',
  ),

  // Index 47 — Level 48
  McqLevel(
    title: 'What is Entanglement?',
    taskDescription: 'Two qubits are entangled when...',
    conceptIntro:
        'You have created and disentangled Bell states. What makes entanglement special?\n\n'
        'A "product state" is one where each qubit can be described independently. '
        'For example |0⟩⊗|1⟩ = |01⟩ is a product state — qubit A is |0⟩ and qubit B is |1⟩. '
        'An entangled state is one where no such separation is possible.',
    options: [
      'Both qubits are in state |0⟩',
      'They are physically close to each other',
      'Their joint state cannot be written as a product of two individual qubit states',
      'One qubit controls the other via a wire',
    ],
    correctOptionIndex: 2,
    hints: [
      'Try to write the Bell state (|00⟩+|11⟩)/√2 as (a|0⟩+b|1⟩)⊗(c|0⟩+d|1⟩) and see what goes wrong.',
      'Expanding the product gives ac|00⟩ + ad|01⟩ + bc|10⟩ + bd|11⟩. '
          'To match the Bell state we need ad = 0 and bc = 0, '
          'but then ac and bd can\'t both be non-zero at the same time.',
      'Physical proximity has nothing to do with entanglement — '
          'entangled particles can be light-years apart and still share quantum correlations.',
    ],
    solutionExplanation:
        'Entanglement is a purely quantum correlation. For the Bell state (|00⟩+|11⟩)/√2, '
        'there is no way to write it as (a|0⟩+b|1⟩)⊗(c|0⟩+d|1⟩). '
        'Measuring one qubit instantly tells you the state of the other — '
        'this is the defining feature that Einstein called "spooky action at a distance".',
  ),

  // ── Measurement Lab ───────────────────────────────────────────────────────
  // Index 48 — Level 49
  MeasurementLabLevel(
    title: 'Measure |+⟩',
    taskDescription:
        r'This qubit is prepared in the superposition state \( |+\rangle = (|0\rangle + |1\rangle)/\sqrt{2} \). '
        r'Press Measure at least 20 times and watch the outcome distribution.',
    conceptIntro: 'Each measurement randomly collapses the superposition. '
        'After many repetitions the histogram converges to the true probabilities — this is the Born rule.',
    numQubits: 1,
    initialQubitsStateString: '0',
    preBuiltCircuit: (circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
    },
    requiredMeasurements: 20,
    hints: [
      'There is nothing to solve here — just observe. '
          'Press Measure and watch the bar chart update with each outcome.',
      'The H gate gives both |0⟩ and |1⟩ the same amplitude 1/√2. '
          'What does the Born rule say about the probability of each outcome?',
      '|1/√2|² = 0.5, so you expect roughly 50 % |0⟩ and 50 % |1⟩. '
          'With 20 measurements you won\'t get exactly 10 each — randomness is real!',
    ],
    solutionExplanation: 'You should see roughly 50 % |0⟩ and 50 % |1⟩. '
        'The H gate gives both amplitudes equal magnitude 1/√2, so |amplitude|² = 0.5 for each. '
        'The more measurements you take, the closer the histogram gets to the true 50/50 split.',
  ),

  // Index 49 — Level 50
  MeasurementLabLevel(
    title: 'Measure Bell State',
    taskDescription:
        r'This 2-qubit circuit is prepared in the Bell state \( |\Phi^+\rangle = (|00\rangle + |11\rangle)/\sqrt{2} \). '
        r'Press Measure at least 20 times. Notice that you only ever see |00⟩ or |11⟩ — never |01⟩ or |10⟩.',
    conceptIntro:
        'In this Bell state, measured in the Z basis, the two qubits always agree — both 0 or '
        'both 1 — however many times you repeat it. Classically correlated random bits can '
        'show the same statistics in this one basis, so this histogram alone does not prove nonclassicality.',
    numQubits: 2,
    initialQubitsStateString: '00',
    preBuiltCircuit: (circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
      circuit.insertDoublePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.cnot), 1, 1, 0,
          isDeletable: false);
    },
    requiredMeasurements: 20,
    hints: [
      'Press Measure several times and note which two-qubit outcomes appear in the histogram.',
      'The Bell state has zero amplitude for |01⟩ and |10⟩. '
          'The Born rule says zero amplitude means zero probability — '
          'those outcomes can never occur.',
      'Compare with two independent 50/50 coins: you\'d sometimes get "heads-tails" or "tails-heads". '
          'A shared classical random source could also force agreement, so stronger evidence for entanglement '
          'compares correlations in incompatible measurement bases.',
    ],
    solutionExplanation:
        'The Bell state has zero amplitude for |01⟩ and |10⟩, so you can never measure those. '
        'The two qubits are entangled — their outcomes are always correlated. '
        'Each outcome |00⟩ and |11⟩ has probability |1/√2|² = 0.5. '
        'These Z-basis results are consistent with entanglement, but identical one-basis statistics '
        'can be produced by classically correlated bits; the quantum distinction appears across incompatible bases.',
  ),

  // ── Fill the Gate ─────────────────────────────────────────────────────────
  // Index 50 — Level 51
  FillTheGateLevel(
    title: 'Fill: Create |+⟩',
    taskDescription:
        r'The circuit starts at \( |0\rangle \). Which single gate transforms it to the superposition state \( |+\rangle \)?',
    conceptIntro:
        'You know several gates by now. Think about which one splits the amplitude equally between |0⟩ and |1⟩.',
    numQubits: 1,
    initialQubitsStateString: '0',
    preBuiltGates: (circuit) {
      // Nothing before the blank — the blank IS the first (and only) gate
    },
    correctGate: Gate.fromIdentifier(SelectedGateType.hadamard),
    options: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.s),
    ],
    solutionFinalVector: [
      [Complex(sqrt1_2)],
      [Complex(sqrt1_2)]
    ],
    hints: [
      'This gate is named after a French mathematician and creates equal superposition.',
      'It\'s the H (Hadamard) gate.',
    ],
    solutionExplanation:
        'H|0⟩ = (|0⟩+|1⟩)/√2. The Hadamard gate is the canonical "superposition creator" — '
        'it maps every basis state to an equal-weight superposition.',
  ),

  // Index 51 — Level 52
  FillTheGateLevel(
    title: 'Fill: Flip the Bit',
    taskDescription:
        r'The circuit starts at \( |1\rangle \). Which gate transforms it back to \( |0\rangle \)?',
    conceptIntro:
        'Some gates simply swap |0⟩ and |1⟩, just like a classical NOT gate.',
    numQubits: 1,
    initialQubitsStateString: '1',
    preBuiltGates: (circuit) {
      // blank is the only gate
    },
    correctGate: Gate.fromIdentifier(SelectedGateType.x),
    options: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.y),
    ],
    solutionFinalVector: [
      [Complex.one()],
      [Complex.zero()]
    ],
    hints: [
      'This gate is the quantum equivalent of a classical NOT gate.',
      'It\'s the X (Pauli-X) gate.',
    ],
    solutionExplanation:
        'X|1⟩ = |0⟩. The Pauli-X gate flips the qubit just like a classical NOT. '
        'It\'s one of the most fundamental single-qubit gates.',
  ),

  // ── Circuit Reading ───────────────────────────────────────────────────────
  // Index 52 — Level 53
  CircuitReadingLevel(
    title: 'Read: H Gate',
    taskDescription:
        r'The circuit below applies a single H gate to \( |0\rangle \). What is the output state?',
    conceptIntro: 'Reading circuits is just as important as building them. '
        'Trace through each gate from left to right to find the final state.',
    numQubits: 1,
    initialQubitsStateString: '0',
    circuit: (circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
    },
    options: [
      r'\( |0\rangle \)',
      r'\( |1\rangle \)',
      r'\( |+\rangle = (|0\rangle + |1\rangle)/\sqrt{2} \)',
      r'\( |-\rangle = (|0\rangle - |1\rangle)/\sqrt{2} \)',
    ],
    correctOptionIndex: 2,
    hints: [
      'Start with |0⟩ and apply H. The H gate maps each basis state to an equal superposition.',
      'H|0⟩ creates equal amplitudes for |0⟩ and |1⟩, both with a positive sign.',
      'The "plus" state |+⟩ = (|0⟩+|1⟩)/√2 has equal positive amplitudes. '
          'The "minus" state |−⟩ = (|0⟩−|1⟩)/√2 has one negative amplitude — '
          'that only appears when H acts on |1⟩.',
    ],
    solutionExplanation:
        'H|0⟩ = (|0⟩+|1⟩)/√2 = |+⟩. The Hadamard maps |0⟩ to the "plus" state '
        'and |1⟩ to the "minus" state. '
        'The key difference is the sign of the |1⟩ amplitude: + for H|0⟩, − for H|1⟩.',
  ),

  // Index 53 — Level 54
  CircuitReadingLevel(
    title: 'Read: Bell State',
    taskDescription:
        r'The circuit applies H to qubit 0, then CNOT(0→1), starting from \( |00\rangle \). What is the output?',
    conceptIntro:
        'You have built this exact circuit before in the Entanglement category. '
        'Now read it analytically — trace the state through each gate step by step '
        'without touching any controls.\n\n'
        'This skill is essential for understanding larger quantum algorithms: '
        'you need to be able to read a circuit diagram and predict its output at a glance.',
    numQubits: 2,
    initialQubitsStateString: '00',
    circuit: (circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.hadamard), 0, 0,
          isDeletable: false);
      circuit.insertDoublePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.cnot), 1, 1, 0,
          isDeletable: false);
    },
    options: [
      r'\( |00\rangle \)',
      r'\( (|00\rangle + |11\rangle)/\sqrt{2} \)',
      r'\( (|01\rangle + |10\rangle)/\sqrt{2} \)',
      r'\( |11\rangle \)',
    ],
    correctOptionIndex: 1,
    hints: [
      'After H on Q0 the state is (|00⟩+|10⟩)/√2. What does CNOT do to each term?',
      'CNOT flips Q1 only when Q0=1. So |10⟩ → |11⟩ and |00⟩ → |00⟩.',
    ],
    solutionExplanation: 'H creates superposition on Q0 giving (|00⟩+|10⟩)/√2. '
        'CNOT(0→1) then flips Q1 when Q0=1, producing (|00⟩+|11⟩)/√2 — the Bell state Φ⁺.',
  ),

  ComposerLevel(
    title: 'Phase Is Hidden',
    taskDescription:
        r'Can something change without changing what we measure? Transform \( |+\rangle \) into \( |-\rangle \).',
    targetStateLabel: '|-⟩',
    targetStateExpression: '|-⟩ = (|0⟩ - |1⟩)/√2',
    mysteryTitle: 'Can something change without changing what we measure?',
    mysteryText:
        'You have seen this kind of hidden change before. Make the same 50/50 state carry the opposite phase so the next puzzles can reveal it.',
    discoveryTitle: 'Phase Is Hidden',
    discoveryText:
        'The Z gate changed |+⟩ into |−⟩. Nothing visible happened to the measurement odds yet, but the state is now ready to behave differently.',
    keyInsight: 'Hidden phase becomes useful when another gate reveals it.',
    whyItMatters:
        'This is the bridge into interference: first phase changes quietly, then later gates make its effects visible.',
    nextMystery:
        'If phase can hide from measurement, can we make it show up as a bit we can see?',
    hints: [
      'The two states have the same probabilities. Look for a gate that changes a sign, not a bit value.',
      'Z leaves |0⟩ unchanged and gives |1⟩ a minus sign.',
    ],
    solutionExplanation:
        'Z(|0⟩ + |1⟩)/√2 = (|0⟩ - |1⟩)/√2. The probabilities are still 50/50, but the phase changed.',
    numQubits: 1,
    initialQubitsStateStr: '|+⟩',
    initialQubitsState: [
      Complex(math.sqrt1_2, 0),
      Complex(math.sqrt1_2, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.z),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex(-math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'HZH = X',
    taskDescription:
        r'Can a phase flip become a bit flip? Starting from \( |0\rangle \), reach \( |1\rangle \) using only H and Z.',
    targetStateExpression: '|1⟩',
    mysteryTitle: 'Can a phase flip become a bit flip?',
    mysteryText:
        'Z only changes phase, so it should not flip |0⟩ into |1⟩ directly. But what if you change the basis before and after the phase flip?',
    discoveryTitle: 'Phase Becomes Bit',
    discoveryText:
        'The first H created two paths. Z changed their phase relationship, and the final H converted that hidden difference into the visible state |1⟩.',
    keyInsight: 'HZH behaves exactly like X.',
    whyItMatters:
        'This is the payoff for hidden phase: a basis change can turn it into something measurement can see.',
    nextMystery:
        'If phase can become a bit, can a bit flip become a phase flip?',
    hints: [
      'Use H to move from the computational basis into the plus/minus basis.',
      'Try placing Z between two H gates.',
    ],
    solutionExplanation:
        'H maps |0⟩ to |+⟩. Z maps |+⟩ to |-⟩. H maps |-⟩ to |1⟩, so HZH acts like X.',
    numQubits: 1,
    initialQubitsStateString: '0',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.z),
    ],
    canonicalSolution: CanonicalComposerSolution([
      const CanonicalCircuitStep.single(
        SelectedGateType.hadamard,
        targetQubit: 0,
      ),
      const CanonicalCircuitStep.single(
        SelectedGateType.z,
        targetQubit: 0,
      ),
      const CanonicalCircuitStep.single(
        SelectedGateType.hadamard,
        targetQubit: 0,
      ),
    ]),
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.one()],
    ],
  ),

  ComposerLevel(
    title: 'HXH = Z',
    taskDescription:
        r'Can a bit flip become a phase flip? Starting from \( |+\rangle \), reach \( |-\rangle \) using only H and X.',
    targetStateLabel: '|-⟩',
    targetStateExpression: '|-⟩ = (|0⟩ - |1⟩)/√2',
    mysteryTitle: 'Can a bit flip become a phase flip?',
    mysteryText:
        'X is a bit flip in the normal |0⟩/|1⟩ basis. But in a different basis, the same operation can change phase instead.',
    discoveryTitle: 'Bit Becomes Phase',
    discoveryText:
        'The Hadamard gates changed the perspective around X. In that perspective, a bit flip produced the same final effect as a phase flip.',
    keyInsight: 'HXH behaves exactly like Z.',
    whyItMatters:
        'Interference depends on perspective. Basis changes decide whether a hidden phase stays hidden or becomes visible.',
    nextMystery:
        'If signs can be moved around, can two paths cancel so completely that an outcome becomes impossible?',
    hints: [
      'Use H to change basis before applying X.',
      'Mirror the previous pattern: H, then X, then H.',
    ],
    solutionExplanation:
        'H maps |+⟩ to |0⟩. X maps |0⟩ to |1⟩. H maps |1⟩ to |-⟩, so HXH acts like Z.',
    numQubits: 1,
    initialQubitsStateStr: '|+⟩',
    initialQubitsState: [
      Complex(math.sqrt1_2, 0),
      Complex(math.sqrt1_2, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.x),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex(-math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Make Zero Impossible',
    taskDescription:
        r'The first H is already placed. Complete the circuit so \( P(|0\rangle)=0 \).',
    targetStateExpression: '|1⟩',
    mysteryTitle: 'Can you completely eliminate one outcome?',
    mysteryText:
        'The pre-built H has created two possible paths. Can you arrange them so the |0⟩ outcome cancels away completely?',
    discoveryTitle: 'Destructive Interference',
    discoveryText:
        'The completed circuit made the |0⟩ paths cancel and the |1⟩ paths reinforce. The result is P(|0⟩) = 0: an outcome disappeared.',
    keyInsight: 'Destructive interference can make an outcome impossible.',
    whyItMatters:
        'Quantum algorithms use this kind of cancellation to suppress wrong answers and make useful outcomes stand out.',
    nextMystery:
        'What is the general rule behind this cancellation and reinforcement?',
    hints: [
      'The pre-built H already created |+⟩. First change it into |−⟩.',
      'After creating |-⟩, use H to turn cancellation into a visible |1⟩ outcome.',
    ],
    solutionExplanation:
        'The pre-built H creates |+⟩. Z changes |+⟩ into |−⟩. H maps |−⟩ to |1⟩, so P(|0⟩)=0.',
    numQubits: 1,
    initialQubitsStateStr: '0',
    initialQubitsState: [
      Complex.one(),
      Complex.zero(),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.one()],
    ],
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.hadamard),
        0,
        0,
        isDeletable: false,
      );
    },
  ),

  ComposerLevel(
    title: 'Hidden Mark',
    taskDescription:
        r'Use one controlled phase operation on \( |+\rangle|1\rangle \). The visible bit probabilities should stay the same, but the control should receive a phase mark.',
    targetStateExpression: '|−⟩|1⟩',
    mysteryTitle: 'Can a controlled operation mark a state invisibly?',
    mysteryText:
        'The target is fixed at |1⟩. Apply a controlled phase operation and look for a change that does not appear as a visible bit flip.',
    discoveryTitle: 'Hidden Information',
    discoveryText:
        'A controlled operation can write information into phase. The measured bit probabilities can look unchanged while the control qubit has changed from |+⟩ to |−⟩.',
    keyInsight:
        'Controlled operations can create hidden phase marks without changing visible bit values.',
    whyItMatters:
        'Quantum algorithms often compute by marking phase first, then revealing that phase later. The useful information is not always visible immediately.',
    nextMystery:
        'What setup lets a controlled operation push phase back onto the control?',
    hints: [
      'Use the controlled phase gate.',
      'The target remains |1⟩; the control receives the phase mark.',
    ],
    solutionExplanation:
        'CZ maps |+⟩|1⟩ to |−⟩|1⟩. No bit flips occur, but the relative phase of the control changes.',
    numQubits: 2,
    initialQubitsStateStr: '|+⟩|1⟩',
    initialQubitsState: [
      Complex.zero(),
      Complex(math.sqrt1_2, 0),
      Complex.zero(),
      Complex(math.sqrt1_2, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cz),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
      [Complex(-math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Control Affects Control',
    taskDescription:
        r'Use one CX on \( |1\rangle|−\rangle \). Interpret the resulting minus sign before the control is put into superposition.',
    targetStateExpression: 'CX|1⟩|−⟩ = -|1⟩|−⟩ ~ |1⟩|−⟩',
    mysteryTitle: 'Can the target setup affect the control logic?',
    mysteryText:
        'The target is prepared as |−⟩. Apply CX and notice that the conditional flip does not show up as an ordinary target bit change.',
    discoveryTitle: 'Phase Carrier',
    discoveryText:
        '|−⟩ is an X eigenstate with eigenvalue −1, so the controlled flip contributes a minus sign. '
        'With the control fixed at |1⟩, that sign is still global phase and does not yet encode observable information.',
    keyInsight:
        'The target supplies a phase factor; it becomes meaningful kickback only when different control branches can receive it differently.',
    whyItMatters:
        'This eigenvalue is the mechanism behind phase kickback. The next level puts the control in superposition so the factor becomes relative phase.',
    nextMystery:
        'What happens when the control is in superposition and only one branch receives that phase?',
    hints: [
      'Use CX with q0 as control and q1 as target.',
      'The target is |−⟩, so a conditional flip becomes a phase effect.',
    ],
    solutionExplanation:
        'CX maps |1⟩|−⟩ to −|1⟩|−⟩ because X|−⟩ = −|−⟩. Since every amplitude '
        'of this product state receives the same minus sign, the output is physically equivalent '
        'to the input. With a superposed control, only one branch receives that factor and it becomes observable relative phase.',
    numQubits: 2,
    initialQubitsStateStr: '|1⟩|−⟩',
    initialQubitsState: [
      Complex.zero(),
      Complex(math.sqrt1_2, 0),
      Complex.zero(),
      Complex(-math.sqrt1_2, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex(-math.sqrt1_2, 0)],
      [Complex.zero()],
      [Complex(math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Unexpected Phase Change',
    taskDescription:
        r'Use one CX on \( |+\rangle|−\rangle \). The target is acted on, but the control should become \( |−\rangle \).',
    targetStateExpression: '|−⟩|−⟩',
    mysteryTitle: 'Why did the qubit that was not targeted change?',
    mysteryText:
        'The controlled gate targets q1, but the phase-sensitive target can kick information back onto q0. Watch which qubit carries the phase after the operation.',
    discoveryTitle: 'Phase Kickback',
    discoveryText:
        'Phase kickback means the controlled operation writes information into the phase of the control. The target enabled the effect, but the stored information appears on the control.',
    keyInsight:
        'Phase kickback stores controlled-operation information in the control qubit phase.',
    whyItMatters:
        'This is a computational effect, not a routing or SWAP effect. The circuit writes a hidden phase mark onto the qubit that can later reveal the answer.',
    nextMystery: 'Does the same controlled circuit always produce kickback?',
    hints: [
      'Use CX with q0 as control and q1 as target.',
      'The target remains |−⟩, while q0 changes from |+⟩ to |−⟩.',
    ],
    solutionExplanation:
        'CX maps |+⟩|−⟩ to |−⟩|−⟩. The target was the gate target, but the phase change is stored on the control.',
    numQubits: 2,
    initialQubitsStateStr: '|+⟩|−⟩',
    initialQubitsState: [
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(-0.5, 0),
      Complex(-0.5, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex(0.5, 0)],
      [Complex(-0.5, 0)],
      [Complex(-0.5, 0)],
      [Complex(0.5, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Setup Matters',
    taskDescription:
        r'Use the same CX circuit on \( |+\rangle|+\rangle \). This time the target setup should prevent phase kickback.',
    targetStateExpression: '|+⟩|+⟩',
    mysteryTitle: 'Does every target state create kickback?',
    mysteryText:
        'Use the same controlled operation as before, but with the target prepared as |+⟩ instead of |−⟩. The circuit is the same; the setup changes the result.',
    discoveryTitle: 'Hidden Communication',
    discoveryText:
        'Phase kickback depends on target preparation. CX on a |−⟩ target writes phase to the control; the same CX on a |+⟩ target leaves this product state unchanged.',
    keyInsight:
        'The same controlled gate can produce different phase outcomes depending on the target state.',
    whyItMatters:
        'Phase kickback is not automatic. Algorithms must prepare the target correctly before controlled logic can encode information into phase.',
    nextMystery:
        'How can a circuit compute a condition, encode it into phase, and then reveal it?',
    hints: [
      'Use CX with q0 as control and q1 as target, just like the previous level.',
      'Because the target is |+⟩, the same gate does not create a kicked-back phase.',
    ],
    solutionExplanation:
        'CX leaves |+⟩|+⟩ unchanged. This boundary case shows that kickback depends on the target state, not just on using a controlled gate.',
    numQubits: 2,
    initialQubitsStateStr: '|+⟩|+⟩',
    initialQubitsState: [
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
    ],
    validationMode: ValidationMode.unitary,
    targetUnitary: [
      [Complex.one(), Complex.zero(), Complex.zero(), Complex.zero()],
      [Complex.zero(), Complex.zero(), Complex.zero(), Complex.one()],
      [Complex.zero(), Complex.zero(), Complex.one(), Complex.zero()],
      [Complex.zero(), Complex.one(), Complex.zero(), Complex.zero()],
    ],
  ),

  ComposerLevel(
    title: 'Compute, Encode, Reveal',
    taskDescription:
        r'Kick phase back onto the control with CX, then use H on the control to reveal the stored phase as \( |1\rangle \).',
    targetStateExpression: '|1⟩|−⟩',
    mysteryTitle: 'How does hidden phase become a useful answer?',
    mysteryText:
        'First use controlled logic to write information into phase. Only after that should interference reveal the stored phase as a visible bit.',
    discoveryTitle: 'The Language of Quantum Algorithms',
    discoveryText:
        'The controlled operation wrote information into the control phase. The final H did not create the information; it only revealed the phase that kickback had already stored.',
    keyInsight:
        'Phase kickback computes into phase; interference is the downstream reveal step.',
    whyItMatters:
        'Oracle-based algorithms use this pattern: compute a condition, encode it as phase, then use interference to make the hidden information measurable.',
    nextMystery:
        'Next, an oracle can mark an answer in phase so later interference can amplify it.',
    hints: [
      'First use CX with q0 as control and q1 as target.',
      'Then apply H to q0 to reveal |−⟩ as |1⟩.',
    ],
    solutionExplanation:
        'CX maps |+⟩|−⟩ to |−⟩|−⟩. H on the control maps |−⟩ to |1⟩, revealing the phase written by kickback.',
    numQubits: 2,
    initialQubitsStateStr: '|+⟩|−⟩',
    initialQubitsState: [
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(-0.5, 0),
      Complex(-0.5, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
      [Complex(-math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Oracle Intuition',
    taskDescription:
        r'Can a hidden rule classify one input differently from the others? Query the rule on \( |++\rangle \).',
    targetStateExpression: 'O|++⟩ = (|00⟩ + |01⟩ + |10⟩ - |11⟩)/2',
    mysteryTitle: 'Can a circuit behave like a hidden rule?',
    mysteryText:
        'An oracle is a black-box function. It receives possible inputs and classifies each one as valid or invalid without directly announcing the answer.',
    discoveryTitle: 'A Special State',
    discoveryText:
        'The hidden rule treated |11⟩ as the valid input and left the other inputs unmarked. The answer was classified, not revealed.',
    keyInsight: 'An oracle is a hidden rule: f(x) returns valid or invalid.',
    whyItMatters:
        'Oracle thinking separates what the rule means from how a circuit implements it. The learner reasons about input classification first.',
    nextMystery:
        'Can a simple rule mark one input while keeping the answer hidden?',
    hints: [
      'Look for the operation that classifies only the input |11⟩ as valid.',
      'The goal is not to read the answer. It is to apply the hidden rule once.',
    ],
    solutionExplanation:
        'The oracle query leaves the invalid inputs unmarked and marks only the valid input |11⟩. That selective classification is the beginning of oracle thinking.',
    numQubits: 2,
    initialQubitsStateStr: '|++⟩',
    initialQubitsState: [
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cz),
    ],
    solutionFinalVector: [
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(-0.5, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Simple Marking Rule',
    taskDescription:
        r'Can a rule mark one valid input without directly revealing it? Query the rule that accepts \( |1\rangle \).',
    targetStateLabel: '|−⟩',
    targetStateExpression: '|−⟩ = (|0⟩ - |1⟩)/√2',
    mysteryTitle: 'Can a rule identify validity without showing the answer?',
    mysteryText:
        'A classical question asks for the answer. An oracle query applies a rule and only labels whether an input is valid.',
    discoveryTitle: 'Hidden Mark',
    discoveryText:
        'The oracle classified |1⟩ as valid while |0⟩ remained unmarked. The valid input was labeled by the rule, not exposed by measurement.',
    keyInsight: 'Oracle output means marked or unmarked, not answer displayed.',
    whyItMatters:
        'This is the query model: ask the hidden function to evaluate inputs, then use the classification later.',
    nextMystery:
        'Can the same idea classify one valid input among several possibilities?',
    hints: [
      'Apply the operation that labels |1⟩ as the accepted input.',
      'Do not look for a measurement result. Look for rule-based classification.',
    ],
    solutionExplanation:
        'The oracle query labels the accepted input |1⟩ and leaves |0⟩ unmarked. The rule has been evaluated without directly displaying the answer.',
    numQubits: 1,
    initialQubitsStateStr: '|+⟩',
    initialQubitsState: [
      Complex(math.sqrt1_2, 0),
      Complex(math.sqrt1_2, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.z),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex(-math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Hidden Structure Effect',
    taskDescription:
        r'Can a hidden rule classify \( |10\rangle \) as valid while the other inputs remain invalid?',
    targetStateExpression: 'O|++⟩ = (|00⟩ + |01⟩ - |10⟩ + |11⟩)/2',
    mysteryTitle: 'Can hidden structure exist before the answer is visible?',
    mysteryText:
        'The oracle applies a function to the input space. It can classify one input as valid even when direct reading has not revealed which input matters.',
    discoveryTitle: 'Oracle',
    discoveryText:
        'The oracle encoded the rule f(10)=1 and f(x)=0 for the other inputs. It marked the valid input without revealing it as a measurement outcome.',
    keyInsight: 'An oracle is a hidden function over possible inputs.',
    whyItMatters:
        'This lifts the idea above individual operations: the important object is the rule that maps inputs to valid or invalid.',
    nextMystery:
        'Why is querying a hidden rule different from checking answers one at a time?',
    hints: [
      'Think of the oracle as the rule f(10)=1.',
      'The other inputs should remain in the unmarked class.',
    ],
    solutionExplanation:
        'The completed oracle query classifies |10⟩ as valid and all other inputs as invalid. The learner-facing idea is the function table, not the internal implementation.',
    numQubits: 2,
    initialQubitsStateStr: '|++⟩',
    initialQubitsState: [
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.cz),
    ],
    solutionFinalVector: [
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(-0.5, 0)],
      [Complex(0.5, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Why Classical Fails',
    taskDescription:
        r'Why is a rule query not the same as checking each answer manually? Query the hidden rule that accepts \( |01\rangle \).',
    targetStateExpression: 'O|++⟩ = (|00⟩ - |01⟩ + |10⟩ + |11⟩)/2',
    mysteryTitle: 'Why is brute-force inspection the wrong model?',
    mysteryText:
        'Classical inspection asks one candidate at a time. Oracle thinking treats the circuit as a black-box function that can be queried as a whole.',
    discoveryTitle: 'Invisible Mark',
    discoveryText:
        'The oracle query encoded f(01)=1 without turning the problem into a visible answer list. Querying the rule is not the same as brute-force inspection.',
    keyInsight:
        'Oracle access evaluates a hidden rule; it does not reveal the answer by itself.',
    whyItMatters:
        'This is the conceptual breakthrough: the algorithm receives structured access to a rule, not a direct answer.',
    nextMystery:
        'What role does this hidden rule play inside a larger algorithm?',
    hints: [
      'Treat |01⟩ as the only input for which f(x)=1.',
      'The goal is a rule query, not a list of tested candidates.',
    ],
    solutionExplanation:
        'The oracle query represents the rule f(01)=1 and f(x)=0 otherwise. This gives structured access to the problem without directly exposing the answer.',
    numQubits: 2,
    initialQubitsStateStr: '|++⟩',
    initialQubitsState: [
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.cz),
    ],
    solutionFinalVector: [
      [Complex(0.5, 0)],
      [Complex(-0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Oracle as Computation Primitive',
    taskDescription:
        r'What have we actually built? Query a reusable oracle whose hidden rule accepts \( |00\rangle \).',
    targetStateExpression: 'O|++⟩ = (-|00⟩ + |01⟩ + |10⟩ + |11⟩)/2',
    mysteryTitle: 'What is an oracle for?',
    mysteryText:
        'An oracle is not the whole algorithm. It is the reusable part that encodes the problem as a hidden function.',
    discoveryTitle: 'Phase Marking',
    discoveryText:
        'You built the abstraction an algorithm needs: a reusable query that classifies |00⟩ as valid and every other input as invalid.',
    keyInsight:
        'An oracle is a computation primitive: query f(x), then use the result later.',
    whyItMatters:
        'Future algorithms can call this hidden rule as a component. Chapter 9 defines the abstraction, not the later extraction step.',
    nextMystery:
        'If an oracle can classify valid inputs, how can a later algorithm make that classification useful?',
    hints: [
      'Think of the function table: f(00)=1 and every other input maps to 0.',
      'Build the reusable query, not a direct answer display.',
    ],
    solutionExplanation:
        'The resulting oracle query classifies |00⟩ as the valid input and the remaining candidates as invalid. That black-box rule is now a reusable computation primitive.',
    numQubits: 2,
    initialQubitsStateStr: '|++⟩',
    initialQubitsState: [
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.cz),
    ],
    solutionFinalVector: [
      [Complex(-0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Why Marking Is Not Enough',
    taskDescription:
        r'A valid state is known, but every outcome is still equally likely. Keep \( |11\rangle \) no more likely than the others.',
    targetStateExpression: 'P(00)=P(01)=P(10)=P(11)=25%',
    mysteryTitle: 'Why is knowing the valid state not enough?',
    mysteryText:
        'A valid answer can be identified without becoming easier to observe. If all probabilities stay equal, knowing validity has not changed the distribution.',
    discoveryTitle: 'Marked But Hidden',
    discoveryText:
        'The valid state |11⟩ still had the same 25% chance as every other state. Identifying the answer is not the same as making it likely.',
    keyInsight:
        'A known valid state must become more likely before measurement is useful.',
    whyItMatters:
        'Amplitude amplification starts from this gap: the goal is not just to know which state is valid, but to concentrate probability toward it.',
    nextMystery: 'Can probability shift toward the valid state?',
    hints: [
      'Focus on the measurement chances, not on naming the valid state.',
      'For this step, the valid state should remain equally likely.',
    ],
    solutionExplanation:
        'The resulting distribution still gives every basis state a 25% chance. The visible lesson is that validity alone has not increased the chance of observing |11⟩.',
    numQubits: 2,
    initialQubitsStateStr: '|++⟩',
    initialQubitsState: [
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cz),
    ],
    solutionFinalVector: [
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(0.5, 0)],
      [Complex(-0.5, 0)],
    ],
  ),

  ComposerLevel(
    title: 'First Sign of Bias',
    taskDescription:
        r'Can a balanced distribution become uneven? Shift \( |++\rangle \) so only two outcomes remain likely.',
    targetStateExpression: 'P(00)=50%, P(10)=50%',
    mysteryTitle: 'Can a balanced distribution become uneven?',
    mysteryText:
        'Before amplification feels useful, the learner needs to see a smaller move: probability does not have to stay spread evenly across every candidate.',
    discoveryTitle: 'Mark Becomes Probability',
    discoveryText:
        'The distribution narrowed from four equally likely outcomes to two likely outcomes. This is the first visible sign that probability can be biased.',
    keyInsight:
        'A probability distribution can become uneven without producing a guaranteed answer.',
    whyItMatters:
        'This bridge keeps Chapter 10 gradual: first observe an uneven distribution, then use that idea to favor a valid state.',
    nextMystery:
        'Can a valid state become more likely without becoming certain?',
    hints: [
      'Aim for two likely outcomes instead of four equal ones.',
      'The final distribution should be biased, not guaranteed.',
    ],
    solutionExplanation:
        'The completed transformation leaves probability on |00⟩ and |10⟩ only. The learner-facing point is the first uneven distribution, not a final answer.',
    numQubits: 2,
    initialQubitsStateStr: '|++⟩',
    initialQubitsState: [
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
    ],
  ),

  ComposerLevel(
    title: 'Reinforcement of Probability',
    taskDescription:
        r'Can a valid state become more likely without becoming certain? Bias the distribution toward \( |11\rangle \).',
    targetStateExpression: 'P(00)=50%, P(11)=50%',
    mysteryTitle:
        'Can a valid state become more likely without becoming certain?',
    mysteryText:
        'Start with every candidate equally likely. The task is only to make |11⟩ more likely than it was before, not to force it as the guaranteed outcome.',
    discoveryTitle: 'Amplitude Amplification',
    discoveryText:
        'The probability of |11⟩ increased from 25% to 50%. That is reinforcement: a stronger preference, but still not a guaranteed result.',
    keyInsight:
        'Reinforcement can increase likelihood before full amplification appears.',
    whyItMatters:
        'This removes the sudden jump from equal probabilities to certainty. The learner sees amplification as a gradual strengthening of likelihood.',
    nextMystery: 'How does a small bias become an amplification pattern?',
    hints: [
      '|11⟩ should become more likely than before, but it should not be the only possible result.',
      'Aim for a weak bias shared with one other outcome.',
    ],
    solutionExplanation:
        'The completed sequence raises |11⟩ to 50% probability while another outcome remains possible. The visible concept is incremental reinforcement.',
    numQubits: 2,
    initialQubitsStateStr: '|++⟩',
    initialQubitsState: [
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
      Complex(0.5, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cz),
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
      [Complex.zero()],
      [Complex(math.sqrt1_2, 0)],
    ],
  ),

  ConceptCheckLevel(
    title: 'Bias Becomes Amplification',
    taskDescription:
        r'A weak bias toward \( |11\rangle \) already exists. Which description correctly turns that bias into amplification?',
    conceptIntro:
        'Read the probability change: amplification means a weak preference becomes stronger without becoming a guaranteed selection.',
    mysteryTitle: 'How does a small bias become an amplification pattern?',
    mysteryText:
        'Level 48 created the first weak preference. This checkpoint asks what should happen next at the probability level only.',
    discoveryTitle: 'Bias Becomes Amplification',
    discoveryText:
        'A small preference for |11⟩ can be strengthened into a larger preference. The result is still a probability bias, not a guaranteed answer.',
    keyInsight: 'Amplification is a strengthened bias toward the valid state.',
    whyItMatters:
        'This level keeps Chapter 10 at the probability layer: small preference first, stronger preference next, full certainty not required.',
    nextMystery: 'What does amplification contribute to search?',
    hints: [
      'Compare before and after probabilities.',
      'The correct answer strengthens the bias without claiming certainty.',
    ],
    solutionExplanation:
        'Before: slight preference for |11⟩. After: stronger preference for |11⟩. The result is still not guaranteed; amplification means strengthened likelihood.',
    options: [
      'Before: slight preference for |11⟩. After: stronger preference for |11⟩, but not certainty.',
      'Before: slight preference for |11⟩. After: |11⟩ is guaranteed and every other outcome disappears.',
      'Before: slight preference for |11⟩. After: each candidate is checked one at a time.',
      'Before: slight preference for |11⟩. After: the distribution stays exactly the same.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'Amplification as Computational Advantage',
    taskDescription:
        'What is the final Chapter 10 takeaway about amplitude amplification?',
    badgeLabel: 'Chapter Synthesis Check',
    conceptIntro:
        'Use the probability model only: weak bias can become stronger bias, and stronger bias makes the valid answer more likely to be observed.',
    mysteryTitle: 'What does amplification contribute to search?',
    mysteryText:
        'Bring the chapter together: amplification is useful because probability can be shifted toward the valid state without treating the result as guaranteed.',
    discoveryTitle: 'Amplification as Computational Advantage',
    discoveryText:
        'A small probability advantage can become a useful bias toward the correct answer. That stronger likelihood is the computational advantage.',
    keyInsight:
        'Amplitude amplification turns weak bias into useful probability advantage.',
    whyItMatters:
        'This is the Chapter 10 abstraction: computation can improve search by increasing likelihood, not by guaranteeing the answer.',
    nextMystery:
        'If we can tune probabilities for search, can we tune them for optimization?',
    hints: [
      'Choose the answer that stays at the probability level.',
      'The correct idea is stronger likelihood, not certainty.',
    ],
    solutionExplanation:
        'Amplitude amplification is the process where a small probability advantage becomes a useful bias toward the correct answer. It improves likelihood without making the outcome deterministic.',
    options: [
      'A small probability advantage can be strengthened into a useful bias toward the correct answer.',
      'The answer becomes guaranteed, so probability no longer matters.',
      'The task is to select one state exactly and ignore probability.',
      'The distribution should stay evenly spread across every candidate.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'Why One Step Is Not Enough',
    taskDescription:
        'One oracle plus amplification pass improves the chance of success. Why might that still not be enough?',
    conceptIntro:
        'Chapter 11 starts above the mechanics. Treat oracle and amplification as abstract steps: one identifies valid states, the other improves their likelihood.',
    mysteryTitle: 'Why is one improvement not always enough?',
    mysteryText:
        'A single pass can make the valid answer more likely, but a small improvement may still leave too much probability on other candidates.',
    discoveryTitle: 'Why One Step Is Not Enough',
    discoveryText:
        'One round can create a useful advantage without making success likely enough. Chapter 11 begins with the need to strengthen that advantage.',
    keyInsight:
        'A probability advantage can be useful before it is strong enough.',
    whyItMatters:
        'This prepares the loop idea: repeated abstract steps can build on an existing probability advantage.',
    nextMystery: 'What changes when the abstract process is repeated?',
    hints: [
      'Do not look for certainty.',
      'Compare a small improvement with a high chance of success.',
    ],
    solutionExplanation:
        'One pass can improve the odds, but the valid answer may still not be likely enough. The next idea is repeating the abstract process to strengthen the advantage.',
    options: [
      'One pass can improve likelihood, but the success probability may still be too low.',
      'One pass always guarantees the correct answer.',
      'One pass is useless because probability cannot change.',
      'One pass means every candidate must be tried separately.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'Iteration Idea',
    taskDescription:
        'What is the new idea when the oracle plus amplification pattern is repeated?',
    conceptIntro:
        'Iteration means using the same abstract pattern again so an existing advantage can become stronger.',
    mysteryTitle: 'What does repetition add?',
    mysteryText:
        'The chapter shift is not a new operation. The shift is using known abstractions repeatedly to improve success likelihood.',
    discoveryTitle: 'Iteration Improves Likelihood',
    discoveryText:
        'Repeating the abstract process can increase the chance of observing a valid answer.',
    keyInsight:
        'Iteration can strengthen a probability advantage across rounds.',
    whyItMatters:
        'Grover intuition depends on understanding repeated abstract steps, not a one-shot transformation.',
    nextMystery: 'What trend appears across repeated rounds?',
    hints: [
      'Think about likelihood across rounds.',
      'The repeated pattern should strengthen the same valid region.',
    ],
    solutionExplanation:
        'Iteration reuses the oracle plus amplification abstractions so the probability advantage can grow across rounds.',
    options: [
      'Repeat the abstract pattern so the valid answer becomes more likely across rounds.',
      'Repeat random guessing without changing the distribution.',
      'Stop after the first small improvement because repetition cannot help.',
      'Replace probability reasoning with exact selection.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'Convergence Toward Solution',
    taskDescription:
        'What should happen to the probability distribution across useful repeated rounds?',
    conceptIntro:
        'Convergence means the distribution trends toward the valid answer as the abstract loop is applied carefully: flat at first, then slightly lifted, then visibly biased.',
    mysteryTitle: 'What trend should the loop create?',
    mysteryText:
        'The learner should track the shape of the probability distribution, not a low-level implementation.',
    discoveryTitle: 'Convergence Toward Solution',
    discoveryText:
        'Repeated rounds can concentrate probability toward valid states, creating a stronger chance of success.',
    keyInsight:
        'Grover loop intuition is about a changing probability shape over time.',
    whyItMatters:
        'This prevents treating Grover as instant success. The value comes from structured probability improvement.',
    nextMystery: 'Why is this different from classical repetition?',
    hints: [
      'Look for a trend, not a single guaranteed jump.',
      'The valid answer should become more likely over useful rounds.',
    ],
    solutionExplanation:
        'Across useful repeated rounds, probability should move toward valid states. The visual story is flat distribution, slight lift, visible bias, then stronger concentration.',
    options: [
      'Probability trends toward valid states across useful repeated rounds.',
      'Probability must stay evenly spread forever.',
      'The valid answer is guaranteed after every single round.',
      'The process works by ignoring the existing bias.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'Classical vs Quantum Iteration',
    taskDescription:
        'Why is this loop idea different from simply guessing again?',
    conceptIntro:
        'Classical repetition retries. Grover-style iteration is different at the abstraction level because it reshapes the probability distribution.',
    mysteryTitle: 'Why is repeated guessing not the same idea?',
    mysteryText:
        'A repeated guess samples again from the same situation. A useful Grover-style loop changes the distribution before the next observation.',
    discoveryTitle: 'Classical vs Quantum Iteration',
    discoveryText:
        'Classical repetition does not by itself reshape probability. The Grover loop idea is repeated probability improvement.',
    keyInsight:
        'The loop matters because it changes the distribution, not because it merely retries.',
    whyItMatters:
        'This keeps the advantage conceptual: improved likelihood is different from repeated brute-force checking.',
    nextMystery: 'How do these pieces become the Grover pattern?',
    hints: [
      'Compare retrying with reshaping likelihood.',
      'The correct answer changes the distribution before measuring.',
    ],
    solutionExplanation:
        'Classical repetition tries again. Grover-style iteration repeatedly improves the probability distribution so valid answers become more likely.',
    options: [
      'Repeated guessing retries; Grover-style iteration strengthens the probability distribution toward valid answers.',
      'Repeated guessing and Grover-style iteration are the same because both use repetition.',
      'Classical repetition automatically increases the probability of the correct answer.',
      'The useful part is ignoring probability and counting attempts only.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'Applying Iteration Thinking to Structured Problems',
    badgeLabel: 'Chapter Synthesis Check',
    taskDescription:
        'How can iteration thinking help with structured selection problems?',
    conceptIntro:
        'Use the whole chapter as a reasoning tool: a weak preference can become useful when a structured process reinforces it repeatedly.',
    mysteryTitle: 'Can the loop idea transfer?',
    mysteryText:
        'The goal is not to build a mechanism. The goal is to recognize when repeated refinement can narrow a structured set of choices.',
    discoveryTitle: 'Cognitive Transfer of Iteration Thinking',
    discoveryText:
        'Iteration thinking transfers to structured problems: start with a weak bias, reinforce it through repeated refinement, and make valid choices easier to select.',
    keyInsight:
        'Bias plus structured repetition can improve selection without checking every option one by one.',
    whyItMatters:
        'This turns Grover loop intuition into a problem-solving pattern learners can apply beyond the chapter.',
    nextMystery:
        'If repeated refinement can guide selection, what other algorithmic patterns can organize hard choices?',
    hints: [
      'Think about a candidate set, not a construction.',
      'Look for weak preference becoming stronger through repeated refinement.',
    ],
    solutionExplanation:
        'The transferable idea is structured refinement: a weak bias toward valid choices can be reinforced across repeated rounds so selection becomes more likely without brute-force checking.',
    options: [
      'Use repeated refinement to strengthen a weak bias toward valid choices in a structured set.',
      'Try every option one by one until the correct choice appears.',
      'Assume the first weak preference is already guaranteed to be correct.',
      'Ignore the structure of the choices and sample randomly each time.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'The Full Picture Appears',
    taskDescription:
        'What is the best high-level description of a quantum algorithm at this point in Qubit Quest?',
    conceptIntro:
        'Chapter 12 is a unification layer. It does not add a new concept; it connects the abstract roles learned across the last three chapters.',
    mysteryTitle: 'What has the pattern become?',
    mysteryText:
        'The learner now steps back from individual ideas and sees the algorithm as a structured process rather than a single clever trick.',
    discoveryTitle: 'Quantum Algorithm Structure',
    discoveryText:
        'A quantum algorithm can be understood as a structured process: define valid solutions, increase their likelihood, and use repetition to build advantage.',
    keyInsight:
        'The algorithmic idea is structure across roles, not one isolated trick.',
    whyItMatters:
        'This gives the learner a stable mental model for future algorithms without reopening lower-level construction details.',
    nextMystery: 'What role does each part play?',
    hints: [
      'Look for the answer that combines roles into one process.',
      'Do not reduce the chapter to one isolated step.',
    ],
    solutionExplanation:
        'The full picture is a structured process: one role defines valid solutions, another increases their likelihood, and iteration turns the combination into useful advantage.',
    options: [
      'A structured process that defines valid solutions, biases selection toward them, and repeats the pattern to build advantage.',
      'A single trick that works because one step already guarantees the answer.',
      'A random retry strategy with no organized roles.',
      'A list of unrelated concepts that do not combine into a process.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'Separation of Roles',
    taskDescription:
        'How should the oracle, amplification, and iteration roles be separated conceptually?',
    conceptIntro:
        'Each role has a distinct job in the abstract model: define what counts, make valid outcomes more likely, and repeat the pattern.',
    mysteryTitle: 'Which part does what?',
    mysteryText:
        'The goal is clean role separation. The learner should not blur definition, likelihood increase, and repetition into one vague idea.',
    discoveryTitle: 'Role Separation in Quantum Algorithms',
    discoveryText:
        'Oracle, amplification, and iteration are distinct roles: define validity, increase likelihood, and combine repeated rounds into advantage.',
    keyInsight:
        'Clear role separation prevents the algorithm from becoming a memorized slogan.',
    whyItMatters:
        'Future algorithm models become easier when the learner can identify what each layer contributes.',
    nextMystery: 'Why does combining roles matter?',
    hints: [
      'One role defines validity.',
      'Another role changes likelihood, and iteration organizes repeated use.',
    ],
    solutionExplanation:
        'The roles separate cleanly: oracle defines valid solutions, amplification increases likelihood of valid solutions, and iteration combines those effects across rounds.',
    options: [
      'Oracle defines valid solutions; amplification increases their likelihood; iteration combines repeated rounds.',
      'Oracle increases likelihood; amplification decides validity; iteration removes structure.',
      'All three roles do exactly the same job.',
      'Iteration replaces both definition and likelihood increase.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'Why Composition Matters',
    taskDescription:
        'Why does computational advantage depend on combining the roles rather than naming them separately?',
    conceptIntro:
        'A role by itself is only part of the story. The useful model is compositional: definition, bias, and repetition work as a layered process.',
    mysteryTitle: 'Why is combination useful?',
    mysteryText:
        'The learner now asks why separate abstractions become more powerful when they are arranged together.',
    discoveryTitle: 'Why Composition Creates Advantage',
    discoveryText:
        'Advantage comes from composition: validity gives direction, likelihood increase gives pressure, and iteration turns pressure into a stronger process.',
    keyInsight:
        'Composition creates advantage because each layer contributes a different kind of structure.',
    whyItMatters:
        'This avoids treating quantum algorithms as vocabulary lists. The power is in how the layers work together.',
    nextMystery:
        'How is this structure different from ordinary repeated search?',
    hints: [
      'A definition alone does not create the full advantage.',
      'A likelihood change becomes more useful when organized by repeated structure.',
    ],
    solutionExplanation:
        'The roles matter because they compose. Validity gives the process a target, likelihood increase biases selection toward that target, and iteration strengthens the organized pattern.',
    options: [
      'The roles compose: define the valid set, bias selection toward it, then repeat the structure to strengthen advantage.',
      'The roles matter only as labels and do not need to interact.',
      'The first role alone guarantees success, so composition is unnecessary.',
      'Composition means ignoring validity and sampling without structure.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'Classical vs Quantum Structure',
    taskDescription:
        'At this meta level, what structural difference separates ordinary repeated search from the quantum algorithm model?',
    conceptIntro:
        'Classical repeated search tries again. The quantum structure discussed here organizes a probability-shaping process around valid solutions.',
    mysteryTitle: 'What is structurally different?',
    mysteryText:
        'The comparison is not about implementation. It is about whether repetition merely retries or whether it is part of a structured probability-shaping system.',
    discoveryTitle: 'Classical vs Quantum Structural Difference',
    discoveryText:
        'Classical search repeatedly checks candidates. The quantum model builds an organized probability-shaping system around valid solutions.',
    keyInsight:
        'The structural difference is repeated checking versus layered probability shaping.',
    whyItMatters:
        'This keeps the comparison at the algorithm-design level, where the learner can reason without implementation details.',
    nextMystery: 'Can the whole model be summarized as a pipeline?',
    hints: [
      'Classical repetition retries or checks.',
      'The quantum model uses a structured probability-shaping process.',
    ],
    solutionExplanation:
        'The difference is structural: classical search repeats checks, while the quantum algorithm model defines validity and shapes probability through an organized repeated process.',
    options: [
      'Classical search repeats checks; the quantum model uses structured probability shaping around valid solutions.',
      'Classical and quantum structures are identical because both involve repetition.',
      'The quantum model is random sampling with no definition of valid solutions.',
      'Classical search always changes the probability distribution before each check.',
    ],
    correctOptionIndex: 0,
  ),

  ConceptCheckLevel(
    title: 'Unified Quantum Algorithm Model',
    badgeLabel: 'Chapter Synthesis Check',
    taskDescription:
        'Which abstract pipeline best summarizes Chapters 9-12 together?',
    conceptIntro:
        'The synthesis is a layered abstract pipeline: define what counts as valid, bias probability toward validity, then iterate the structure.',
    mysteryTitle: 'What is the unified model?',
    mysteryText:
        'The learner should leave the chapter with a portable algorithm model, not a construction recipe.',
    discoveryTitle: 'Unified Quantum Algorithm Model',
    discoveryText:
        'The unified model is define -> bias -> iterate: define valid solutions, increase their likelihood, and repeat the structure to build advantage.',
    keyInsight:
        'Quantum algorithm thinking can be modeled as a layered pipeline: define, bias, iterate.',
    whyItMatters:
        'This provides a clean bridge from beginner discoveries to later algorithm chapters.',
    nextMystery:
        'What other quantum algorithm families use layered abstract structure?',
    hints: [
      'Look for a three-layer pipeline.',
      'The correct answer stays conceptual: define, bias, iterate.',
    ],
    solutionExplanation:
        'The unified abstract model is define -> bias -> iterate. It unifies oracle thinking, amplification, and iteration without adding lower-level construction details.',
    options: [
      'Define valid solutions -> bias probability toward them -> iterate the structure to build advantage.',
      'Guess randomly -> ignore validity -> stop after one attempt.',
      'Define nothing -> bias nothing -> repeat without structure.',
      'Check every candidate one by one until the answer appears.',
    ],
    correctOptionIndex: 0,
  ),

  ComposerLevel.fromBinaryString(
    title: 'The First Qubit',
    taskDescription:
        r'Can a quantum bit store information? Transform \( |0\rangle \) into \( |1\rangle \).',
    targetStateExpression: '|1⟩',
    mysteryTitle: 'Can a quantum bit store information?',
    mysteryText:
        'Start with the simplest possible quantum register: one qubit showing |0⟩. Can a gate make it carry a different value?',
    discoveryTitle: 'Information',
    discoveryText:
        'The X gate changed |0⟩ into |1⟩. The qubit is not just a label on a wire; it is a state a circuit can transform.',
    keyInsight: 'A qubit can store a state that a circuit changes.',
    whyItMatters:
        'Every later puzzle starts from this move: prepare information, transform it, then inspect what changed.',
    nextMystery: 'Can a quantum change be undone?',
    hints: [
      'There is only one gate available.',
      'Use X to flip |0⟩ into |1⟩.',
    ],
    solutionExplanation:
        'X flips the qubit from |0⟩ to |1⟩. This is the first information transformation.',
    numQubits: 1,
    initialQubitsStateString: '0',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
    ],
    canonicalSolution: CanonicalComposerSolution([
      const CanonicalCircuitStep.single(
        SelectedGateType.x,
        targetQubit: 0,
      ),
    ]),
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.one()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Undo The Change',
    taskDescription:
        r'Can a change be reversed? The qubit has already been flipped. Return it to \( |0\rangle \).',
    targetStateExpression: '|0⟩',
    mysteryTitle: 'Can a change be reversed?',
    mysteryText:
        'The circuit has already flipped the qubit. Instead of erasing the circuit, try to use another operation to retrace the change.',
    discoveryTitle: 'Reversibility',
    discoveryText:
        'A second X brought the qubit back to |0⟩. The first gate did not destroy the original information; its effect could be reversed.',
    keyInsight: 'Quantum gates act like reversible transformations.',
    whyItMatters:
        'Quantum circuits are built from operations that preserve enough structure to be undone or combined with other operations.',
    nextMystery: 'Can extra moves cancel out?',
    hints: [
      'The first X has already been placed.',
      'X followed by X returns the qubit to its starting state.',
    ],
    solutionExplanation:
        'The pre-built X flips |0⟩ to |1⟩. A second X flips |1⟩ back to |0⟩, so X followed by X restores the original state.',
    numQubits: 1,
    initialQubitsStateString: '0',
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
          Gate.fromIdentifier(SelectedGateType.x), 0, 0,
          isDeletable: false);
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
    ],
    solutionFinalVector: [
      [Complex.one()],
      [Complex.zero()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Different Paths',
    taskDescription:
        r'Can extra moves cancel out? Reach \( |1\rangle \) from \( |0\rangle \) after adding more than one gate.',
    targetStateExpression: '|1⟩',
    mysteryTitle: 'Can extra moves cancel out?',
    mysteryText:
        'A circuit is not judged by how many gates it contains. Try making a longer route where part of the route erases itself.',
    discoveryTitle: 'Equivalent Results',
    discoveryText:
        'Your longer route still ended at |1⟩ because its extra X gates canceled in pairs. The whole circuit matters more than any single step.',
    keyInsight: 'A circuit has an overall effect, and some steps can cancel.',
    whyItMatters:
        'Later puzzles use the same idea with less obvious gates: build a useful transformation by combining pieces that may undo, redirect, or reveal each other.',
    nextMystery: 'Can one circuit transform a whole pattern?',
    hints: [
      'Build a route with more gates than the direct answer needs.',
      'Two neighboring X gates cancel; the remaining X sets the final state.',
    ],
    solutionExplanation:
        'An odd number of X gates, such as X then X then X, reaches |1⟩ because the extra flips cancel in pairs. The circuit is longer, but its net effect is still a single flip.',
    numQubits: 1,
    initialQubitsStateString: '0',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.one()],
    ],
    // "after adding more than one gate" (v2.6 M12B, M12A-D05).
    minimumLearnerGates: 2,
  ),

  ComposerLevel.fromBinaryString(
    title: 'Information Patterns',
    taskDescription:
        r'Can information move through multiple states? Transform \( |00\rangle \) into \( |11\rangle \).',
    targetStateExpression: '|11⟩',
    mysteryTitle: 'Can information move through multiple states?',
    mysteryText:
        'One qubit can change, but useful registers contain patterns. Can you transform both parts of the pattern without treating them as one big switch?',
    discoveryTitle: 'State Transformations',
    discoveryText:
        'Each wire carried one piece of the pattern. Changing both pieces transformed the register from |00⟩ into |11⟩.',
    keyInsight: 'Multi-qubit states are information patterns.',
    whyItMatters:
        'Quantum algorithms work on registers, not isolated symbols. Even simple gates can reshape a complete pattern.',
    nextMystery: 'What is the thing being transformed?',
    hints: [
      'Each qubit needs to change from 0 to 1.',
      'Use one X on each qubit.',
    ],
    solutionExplanation:
        'X on each qubit flips both bits of information, changing |00⟩ into |11⟩.',
    numQubits: 2,
    initialQubitsStateString: '00',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'What Have We Learned?',
    taskDescription:
        r'What is a qubit really? Transform the information pattern \( |01\rangle \) into \( |10\rangle \).',
    targetStateExpression: '|10⟩',
    mysteryTitle: 'What is a qubit really?',
    mysteryText:
        'You have flipped, undone, canceled, and changed patterns. Use one final pattern change to name what the circuit has been acting on.',
    discoveryTitle: 'The Quantum Bit',
    discoveryText:
        'The circuit changed |01⟩ into |10⟩ by transforming each qubit. A qubit is the basic piece of information inside the register.',
    keyInsight: 'Qubits are the transformable units of quantum information.',
    whyItMatters:
        'Everything next asks a sharper question: if a qubit can change, will measurement always show that change?',
    nextMystery: 'Can a circuit change something we cannot see yet?',
    hints: [
      'Both qubits need to change.',
      'Use X on each qubit to swap the pattern from |01⟩ to |10⟩.',
    ],
    solutionExplanation:
        'X flips each qubit: the 0 becomes 1 and the 1 becomes 0. The information pattern changes from |01⟩ to |10⟩.',
    numQubits: 2,
    initialQubitsStateString: '01',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
      [Complex.zero()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Nothing Happened?',
    taskDescription:
        r'Can a quantum state change without changing its measurement? Use Z on \( |0\rangle \).',
    targetStateExpression: 'Z|0⟩ = |0⟩',
    mysteryTitle:
        'Can a quantum state change without changing its measurement?',
    mysteryText:
        'So far, every useful change moved a visible 0 or 1. Try a gate whose action is real, even though this starting state still measures the same way.',
    discoveryTitle: 'Hidden Change',
    discoveryText:
        'Z was applied, but |0⟩ still measured as |0⟩. The surprise is that a gate can be part of the circuit even when this particular input hides its effect.',
    keyInsight:
        'A gate can have a real action without changing every visible outcome.',
    whyItMatters:
        'This separates “nothing visible happened” from “nothing happened.” Quantum puzzles often depend on that difference.',
    nextMystery: 'Where can an invisible effect leave a trace?',
    hints: [
      'There is only one gate available.',
      'Use Z and notice that this input hides the gate in the measured result.',
    ],
    solutionExplanation:
        'Z leaves |0⟩ unchanged for this input. The operation is still part of the circuit; this state simply does not expose its sign-changing side.',
    numQubits: 1,
    initialQubitsStateString: '0',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.z),
    ],
    solutionFinalVector: [
      [Complex.one()],
      [Complex.zero()],
    ],
    validationMode: ValidationMode.unitary,
    targetUnitary: [
      [Complex.one(), Complex.zero()],
      [Complex.zero(), Complex(-1, 0)],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'The Invisible Difference',
    taskDescription:
        r'Apply Z to \( |1\rangle \). Did the physical state change, or only its vector representation?',
    targetStateExpression: 'Z|1⟩ = -|1⟩ ~ |1⟩',
    mysteryTitle:
        'Can two different vectors represent the same physical state?',
    mysteryText:
        'Now try the same gate on |1⟩. The measured bit will not flip, but watch the state expression for a trace that was missing before.',
    discoveryTitle: 'Invisible Difference',
    discoveryText:
        'The displayed vector picked up a minus sign, but that sign multiplies the whole state. '
        '|1⟩ and −|1⟩ are two mathematical representatives of the same physical pure state.',
    keyInsight:
        'Quantum mechanics ignores an overall global phase applied equally to every amplitude.',
    whyItMatters:
        'This prevents a common mistake: only phase relationships between components can change later physical predictions.',
    nextMystery: 'What happens when only one piece gets the sign?',
    hints: [
      'Use the same gate as before, but start from the state where its sign effect appears.',
      'Z does not flip |1⟩ into |0⟩; it attaches a minus sign to |1⟩.',
    ],
    solutionExplanation:
        'Z writes |1⟩ as −|1⟩. The vectors differ by a global phase of π, so they represent '
        'the same physical pure state and the same Bloch-sphere point. In the next level, Z changes '
        'only one component of a superposition; that relative phase is physically meaningful.',
    numQubits: 1,
    initialQubitsStateString: '1',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.z),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex(-1, 0)],
    ],
    validationMode: ValidationMode.unitary,
    targetUnitary: [
      [Complex.one(), Complex.zero()],
      [Complex.zero(), Complex(-1, 0)],
    ],
  ),

  ComposerLevel(
    title: 'The Minus Sign',
    taskDescription:
        r'Why does a minus sign matter? Create the phase-flipped \( |-\rangle \) state.',
    targetStateLabel: '|-⟩',
    targetStateExpression: '(|0⟩ - |1⟩)/√2',
    mysteryTitle: 'Why does a minus sign matter?',
    mysteryText:
        'A balanced state has two pieces. If only one piece receives the minus sign, the odds still look balanced, but the relationship between the pieces changes.',
    discoveryTitle: 'Relative Phase',
    discoveryText:
        'The state still gives equal chances of |0⟩ and |1⟩, but the sign between the two pieces changed. That relationship is relative phase.',
    keyInsight: 'Relative phase is a sign relationship inside a state.',
    whyItMatters:
        'Relative phase is where the hidden sign becomes useful: later gates can make different relationships produce different outcomes.',
    nextMystery: 'Can phase act like memory?',
    hints: [
      'You are already balanced between |0⟩ and |1⟩.',
      'Use Z to change the relationship between the two pieces.',
    ],
    solutionExplanation:
        'Z changes |+⟩ into |−⟩ by giving only the |1⟩ part a minus sign. The important change is the relationship between the two amplitudes.',
    numQubits: 1,
    initialQubitsStateStr: '|+⟩',
    initialQubitsState: [
      Complex(math.sqrt1_2, 0),
      Complex(math.sqrt1_2, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.z),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex(-math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Hidden Information',
    taskDescription:
        r'Can information be stored in phase? Change \( |-\rangle \) back into \( |+\rangle \).',
    targetStateLabel: '|+⟩',
    targetStateExpression: '(|0⟩ + |1⟩)/√2',
    mysteryTitle: 'Can information be stored in phase?',
    mysteryText:
        'The possible outcomes are unchanged. The puzzle is whether changing only the relationship between them can still count as changing information.',
    discoveryTitle: 'Phase Information',
    discoveryText:
        'Z changed |−⟩ back into |+⟩. Nothing about the 50/50 odds changed, but the phase relationship did.',
    keyInsight:
        'Quantum information can live in relationships, not only values.',
    whyItMatters:
        'Future algorithms mark and guide answers by changing relationships first, then making those changes visible later.',
    nextMystery: 'Can a hidden relationship become a visible result?',
    hints: [
      'The target restores the plus relationship between the two pieces.',
      'Use the same gate again; phase changes can be reversible too.',
    ],
    solutionExplanation:
        'Z changes |−⟩ back into |+⟩. The outcome options stay the same, but the phase relationship is restored.',
    numQubits: 1,
    initialQubitsStateStr: '|−⟩',
    initialQubitsState: [
      Complex(math.sqrt1_2, 0),
      Complex(-math.sqrt1_2, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.z),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex(math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel(
    title: 'What Did We Actually Discover?',
    taskDescription:
        r'What was changing all along? Turn the hidden change in \( |+\rangle \) into the visible state \( |1\rangle \).',
    targetStateExpression: '|1⟩',
    mysteryTitle: 'What was changing all along?',
    mysteryText:
        'You have changed values, signs, and relationships. Now build the reveal: make phase affect the measured bit.',
    discoveryTitle: 'Phase',
    discoveryText:
        'Z created a relative-phase relationship, then H recombined the amplitudes so they interfered. The hidden phase became the visible outcome |1⟩.',
    keyInsight:
        'Relative phase becomes observable when later operations make amplitudes interfere.',
    whyItMatters:
        'This is the bridge into the next chapters: quantum circuits can store useful structure in phase, then reveal it through later transformations.',
    nextMystery: 'Can a qubit be more than 0 or 1?',
    hints: [
      'First create the phase relationship with Z.',
      'Then use H to read that relationship as a definite bit value.',
    ],
    solutionExplanation:
        'Z changes |+⟩ into |−⟩. H then maps |−⟩ to |1⟩, turning phase into a visible result.',
    numQubits: 1,
    initialQubitsStateStr: '|+⟩',
    initialQubitsState: [
      Complex(math.sqrt1_2, 0),
      Complex(math.sqrt1_2, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.z),
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.one()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'The Third State',
    taskDescription:
        r'Must a qubit always be 0 or 1? Create a state that is neither \( |0\rangle \) nor \( |1\rangle \).',
    targetStateLabel: '|+⟩',
    targetStateExpression: '(|0⟩ + |1⟩)/√2',
    mysteryTitle: 'Must a qubit always be 0 or 1?',
    mysteryText:
        'You have changed qubits between 0 and 1, and you have seen hidden phase. Now try making a state that does not look like either classical option.',
    discoveryTitle: 'The Third State',
    discoveryText:
        'The qubit is no longer just |0⟩ or just |1⟩. It has become a balanced combination of both possibilities.',
    keyInsight: 'A qubit can exist in a combination of possibilities.',
    whyItMatters:
        'Quantum computing becomes powerful because qubits are not restricted to classical states.',
    nextMystery: 'What happens if we measure this strange state?',
    hints: [
      'There is only one gate available.',
      'Use the gate and watch the probability bars split evenly.',
    ],
    solutionExplanation:
        'The circuit creates |+⟩, a state with both |0⟩ and |1⟩ present at the same time.',
    numQubits: 1,
    initialQubitsStateString: '0',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex(math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Fifty Fifty',
    taskDescription:
        r'What outcome will appear when we measure a superposition? Create a state with equal probability of \( |0\rangle \) and \( |1\rangle \).',
    targetStateLabel: '|-⟩',
    targetStateExpression: '(|0⟩ - |1⟩)/√2',
    mysteryTitle: 'What outcome will appear when we measure a superposition?',
    mysteryText:
        'A qubit can hold more than one possibility before measurement. Make a state where neither outcome has all the probability.',
    discoveryTitle: 'Two Possibilities',
    discoveryText:
        'The state now gives |0⟩ half the time and |1⟩ half the time. The outcome is uncertain, but the probabilities are precise.',
    keyInsight: 'A superposition can create precise measurement odds.',
    whyItMatters:
        'Quantum algorithms use exact probability patterns, not vague randomness.',
    nextMystery: 'If measurement is uncertain, is the state just random?',
    hints: [
      'Start from |1⟩ and use the only available gate.',
      'The goal is equal probabilities, not a single certain outcome.',
    ],
    solutionExplanation:
        'The circuit turns |1⟩ into a balanced state. Measurement can now produce either |0⟩ or |1⟩ with equal probability.',
    numQubits: 1,
    initialQubitsStateString: '1',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex(-math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel(
    title: 'Precise, Not Random',
    taskDescription:
        r'If measurement is uncertain, is the state just random? Turn \( |+\rangle \) back into \( |0\rangle \).',
    targetStateExpression: '|0⟩',
    mysteryTitle: 'If measurement is uncertain, is the state just random?',
    mysteryText:
        'A balanced state can look like a coin toss when measured. Test whether it is still a precise state that a gate can control.',
    discoveryTitle: 'Precise Superposition',
    discoveryText:
        'The balanced state returned cleanly to |0⟩. Superposition is not uncontrolled randomness; it is a precise state.',
    keyInsight: 'A superposition can be reversed by the right operation.',
    whyItMatters:
        'This makes superposition useful in circuits: gates can create it, transform it, and turn it back into certainty.',
    nextMystery: 'Can we prepare a balanced state on purpose?',
    hints: [
      'Use the gate that created |+⟩ from |0⟩.',
      'The same operation can also turn |+⟩ back into |0⟩.',
    ],
    solutionExplanation:
        'H turns |+⟩ back into |0⟩. The state had uncertain measurement outcomes, but it was still exactly controllable.',
    numQubits: 1,
    initialQubitsStateStr: '|+⟩',
    initialQubitsState: [
      Complex(math.sqrt1_2, 0),
      Complex(math.sqrt1_2, 0),
    ],
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex.one()],
      [Complex.zero()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Build The Balance',
    taskDescription:
        r'Can we prepare uncertainty on purpose? Transform \( |1\rangle \) into the balanced \( |+\rangle \) state.',
    targetStateLabel: '|+⟩',
    targetStateExpression: '(|0⟩ + |1⟩)/√2',
    mysteryTitle: 'Can we prepare uncertainty on purpose?',
    mysteryText:
        'Superposition is not something that only happens by accident. Set up the input, then create the balanced state deliberately.',
    discoveryTitle: 'Prepared Possibilities',
    discoveryText:
        'You first prepared the right starting value, then created the balanced state. Superposition can be built intentionally.',
    keyInsight: 'Superposition can be prepared as part of a planned circuit.',
    whyItMatters:
        'Useful quantum circuits prepare the state they need before using it.',
    nextMystery: 'Can a superposition be only one step in a larger plan?',
    hints: [
      'Using H immediately from |1⟩ gives the wrong balanced state.',
      'First flip |1⟩ to |0⟩, then create |+⟩.',
    ],
    solutionExplanation:
        'X changes |1⟩ to |0⟩. H then creates |+⟩, the balanced superposition with equal |0⟩ and |1⟩ parts.',
    numQubits: 1,
    initialQubitsStateString: '1',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex(math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'What Is Superposition?',
    taskDescription:
        r'Can superposition be placed on one qubit inside a larger register? Transform \( |10\rangle \) into \( |+0\rangle \).',
    targetStateLabel: '|+0⟩',
    targetStateExpression: '(|00⟩ + |10⟩)/√2',
    mysteryTitle: 'Can only one qubit become superposed?',
    mysteryText:
        'A register can contain more than one qubit. Prepare the register, then place superposition only where it is needed.',
    discoveryTitle: 'Superposition',
    discoveryText:
        'Only one qubit became superposed while the other stayed definite. Superposition can be placed precisely inside a larger register.',
    keyInsight:
        'Superposition is a controllable resource; it does not have to affect every qubit.',
    whyItMatters:
        'Larger quantum circuits prepare specific qubits in superposition while keeping other qubits fixed for the next step.',
    nextMystery: 'Can prepared possibilities change what we measure next?',
    hints: [
      'The second qubit should stay 0 in the final state.',
      'First change |10⟩ to |00⟩, then apply H only to the first qubit.',
    ],
    solutionExplanation:
        'X changes the first ket position from 1 to 0, giving |00⟩. H on that same position then creates |+0⟩ = (|00⟩ + |10⟩)/√2 while the other qubit stays |0⟩.',
    numQubits: 2,
    initialQubitsStateString: '10',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Together',
    taskDescription:
        r'Can two qubits be prepared together? Transform \( |00\rangle \) into \( |11\rangle \).',
    targetStateExpression: '|11⟩',
    mysteryTitle: 'Can two qubits be prepared together?',
    mysteryText:
        'So far, one qubit has carried the story. Now there are two. Can you prepare a state that describes both qubits at once?',
    discoveryTitle: 'Two Qubits',
    discoveryText:
        'The state now describes a pair of qubits together. A quantum system can contain more than one qubit.',
    keyInsight: 'A quantum system can contain multiple qubits.',
    whyItMatters: 'Real quantum algorithms use many qubits at once.',
    nextMystery: 'Can two qubits become connected?',
    hints: [
      'Both qubits need to change from 0 to 1.',
      'Use one X on each qubit.',
    ],
    solutionExplanation:
        'Each X flips one qubit, preparing the combined two-qubit state |11⟩.',
    numQubits: 2,
    initialQubitsStateString: '00',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Connected',
    taskDescription:
        r'Can changing one qubit affect another? Use the controlled operation to transform \( |10\rangle \) into \( |11\rangle \).',
    targetStateExpression: '|11⟩',
    mysteryTitle: 'Can changing one qubit affect another?',
    mysteryText:
        'One qubit is already active. Can it act as a condition that changes the other qubit?',
    discoveryTitle: 'Correlation',
    discoveryText:
        'Q0 changed only because Q1 was set to 1. CNOT made Q1 control whether Q0 flipped.',
    keyInsight:
        'A controlled gate lets one qubit\'s value decide what happens to another.',
    whyItMatters: 'Correlation is the first step toward entanglement.',
    nextMystery: 'Is correlation the same as entanglement?',
    hints: [
      'Kets are written |Q1 Q0⟩, so in |10⟩, Q1=1 and Q0=0. Use Q1 as the control.',
      'CNOT(Q1→Q0) flips Q0 because control Q1 is 1.',
    ],
    solutionExplanation:
        'CNOT(Q1→Q0)|10⟩ = |11⟩. Q1=1, so it triggers a flip on Q0.',
    numQubits: 2,
    initialQubitsStateString: '10',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'The Bell State',
    taskDescription:
        r'Can two qubits become one quantum system? Transform \( |00\rangle \) into Bell State \( \Phi^+ \).',
    targetStateLabel: '|Φ⁺⟩',
    targetStateExpression: '(|00⟩ + |11⟩)/√2',
    mysteryTitle: 'Can two qubits become one quantum system?',
    mysteryText:
        'A superposition can hold more than one possibility. A controlled operation can connect qubits. What happens when those ideas meet?',
    discoveryTitle: 'Bell State',
    discoveryText:
        'The result is not two independent qubits. The state belongs to the pair as a whole.',
    keyInsight: 'The two qubits can no longer be described independently.',
    whyItMatters:
        'Entanglement is one of the defining features of quantum computing.',
    nextMystery: 'What makes entanglement different from ordinary correlation?',
    hints: [
      'First create a split possibility on q0.',
      'Then connect q1 to q0 with CX.',
    ],
    solutionExplanation:
        'The circuit creates a state where the pair is either |00⟩ or |11⟩ together. That shared state is the Bell state Φ⁺.',
    numQubits: 2,
    initialQubitsStateString: '00',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    canonicalSolution: CanonicalComposerSolution([
      const CanonicalCircuitStep.single(
        SelectedGateType.hadamard,
        targetQubit: 0,
      ),
      const CanonicalCircuitStep.controlled(
        SelectedGateType.cnot,
        controlQubit: 0,
        targetQubit: 1,
      ),
    ]),
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
      [Complex.zero()],
      [Complex(math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'More Than Correlation',
    taskDescription:
        r'Why is entanglement special? Create a Bell state from \( |10\rangle \).',
    targetStateLabel: '|Ψ⁺⟩',
    targetStateExpression: '(|01⟩ + |10⟩)/√2',
    mysteryTitle: 'Why is entanglement special?',
    mysteryText:
        'Ordinary correlation says two values match. Entanglement is deeper: the whole pair has a state that cannot be assigned to each qubit separately.',
    discoveryTitle: 'One Quantum System',
    discoveryText:
        'The pair is now described as one shared quantum state. Looking for a separate state of each qubit is no longer enough.',
    keyInsight: 'Entangled qubits form a single quantum state.',
    whyItMatters:
        'Quantum communication and quantum algorithms rely on entanglement.',
    nextMystery: 'Can entanglement survive if we look at only one qubit?',
    hints: [
      'Start by splitting the first qubit into two possibilities.',
      'Then use CX to connect the second qubit to those possibilities.',
    ],
    solutionExplanation:
        'The circuit creates the Bell state Ψ⁺, where the possibilities |01⟩ and |10⟩ have the same positive phase. The state belongs to the two-qubit system, not to either qubit alone.',
    numQubits: 2,
    initialQubitsStateString: '10',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex(math.sqrt1_2, 0)],
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'What Is Entanglement?',
    taskDescription:
        r'What have we actually discovered? Prepare the entangled state \( (|00\rangle - |11\rangle)/\sqrt{2} \).',
    targetStateLabel: '|Φ⁻⟩',
    targetStateExpression: '(|00⟩ - |11⟩)/√2',
    mysteryTitle: 'What have we actually discovered?',
    mysteryText:
        'You have seen two qubits act as one shared system. Prepare one more entangled state and focus on what cannot be described separately.',
    discoveryTitle: 'Entanglement',
    discoveryText:
        'The final state is a property of the pair. It cannot be explained as one independent state for q0 and another independent state for q1.',
    keyInsight:
        'Some quantum states cannot be broken into separate qubit descriptions.',
    whyItMatters:
        'Entanglement enables quantum communication, teleportation, and many quantum algorithms.',
    nextMystery:
        'If qubits can become one system, how does information move through that system?',
    hints: [
      'Begin with q1 set to 1.',
      'Create a split possibility on q0, then connect the qubits with CX.',
    ],
    solutionExplanation:
        'The circuit prepares the Bell state Φ⁻, where the possibilities |00⟩ and |11⟩ belong to the whole system with a relative minus sign.',
    numQubits: 2,
    initialQubitsStateString: '01',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
      [Complex.zero()],
      [Complex(-math.sqrt1_2, 0)],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'The Control Qubit',
    taskDescription:
        r'Can one qubit decide what happens to another? Use CX to transform \( |01\rangle \) into \( |11\rangle \).',
    targetStateExpression: '|11⟩',
    mysteryTitle: 'Can one qubit decide what happens to another?',
    mysteryText:
        'A two-qubit circuit can contain a decision: one qubit can determine whether another qubit changes.',
    discoveryTitle: 'Control',
    discoveryText:
        'The target changed only because the control was active. The operation was not just on one wire; it depended on information in another qubit.',
    keyInsight:
        'A controlled gate applies its operation only when its control qubit is 1.',
    whyItMatters: 'Quantum algorithms rely heavily on controlled operations.',
    nextMystery: 'Can information travel between qubits?',
    hints: [
      'The active qubit should control the other one.',
      'Use CX so the second qubit changes only when the control is active.',
    ],
    solutionExplanation:
        'CX used the active qubit as a condition and flipped the other qubit, producing |11⟩.',
    numQubits: 2,
    initialQubitsStateString: '01',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Conditional Action',
    taskDescription:
        r'Can the same gate behave differently depending on the input? Use CX on \( |00\rangle \).',
    targetStateExpression: 'CX|00⟩ = |00⟩',
    mysteryTitle:
        'Can the same gate behave differently depending on the input?',
    mysteryText:
        'A controlled operation does not always visibly change the bits. Its effect depends on the information already present.',
    discoveryTitle: 'Conditional Action',
    discoveryText:
        'The controlled operation was applied, but the target did not flip because the control was inactive.',
    keyInsight:
        'The effect of a gate can depend on the state of another qubit.',
    whyItMatters: 'Conditional logic is fundamental to quantum circuits.',
    nextMystery: 'Can information move from one qubit to another?',
    hints: [
      'There is only one gate available.',
      'Use CX and notice that the state can stay the same for a meaningful reason.',
    ],
    solutionExplanation:
        'CX checks the control. When the control is 0, the target is left alone.',
    numQubits: 2,
    initialQubitsStateString: '00',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex.one()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
    ],
    validationMode: ValidationMode.unitary,
    targetUnitary: [
      [Complex.one(), Complex.zero(), Complex.zero(), Complex.zero()],
      [Complex.zero(), Complex.zero(), Complex.zero(), Complex.one()],
      [Complex.zero(), Complex.zero(), Complex.one(), Complex.zero()],
      [Complex.zero(), Complex.one(), Complex.zero(), Complex.zero()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Information Transfer',
    taskDescription:
        r'Can information be transferred between qubits? Create information on one qubit, then propagate it to the other.',
    targetStateExpression: '|11⟩',
    mysteryTitle: 'Can information be transferred between qubits?',
    mysteryText:
        'A circuit can create information on one qubit and then let that information affect another qubit.',
    discoveryTitle: 'Information Transfer',
    discoveryText:
        'The first change made one qubit active. The controlled step propagated that information across the two-qubit system.',
    keyInsight: 'Information can be propagated through a quantum circuit.',
    whyItMatters: 'Large algorithms coordinate information across many qubits.',
    nextMystery: 'Can information move in both directions?',
    hints: [
      'First create an active control.',
      'Then use CX to pass that information to the other qubit.',
    ],
    solutionExplanation:
        'X creates the active qubit. CX then uses that information to flip the other qubit, producing |11⟩.',
    numQubits: 2,
    initialQubitsStateString: '00',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Swap Places',
    taskDescription:
        r'Can two qubits exchange their information? Build a reusable SWAP circuit using only CX. It should swap any two-qubit input, including \( |10\rangle \rightarrow |01\rangle \).',
    targetStateExpression: 'SWAP gate',
    mysteryTitle: 'Can two qubits exchange their information?',
    mysteryText:
        'A shortcut can solve one displayed input. A true SWAP circuit must exchange the two qubits for every possible input.',
    discoveryTitle: 'Swap',
    discoveryText:
        'Three controlled steps build a reusable SWAP. Two CX gates can solve this one visible input, but the third step is what makes the exchange work as a general operation.',
    keyInsight:
        'A circuit can match one example without being the correct reusable operation.',
    whyItMatters:
        'Real quantum hardware often requires routing information between qubits.',
    nextMystery: 'What happens when many qubits share information?',
    hints: [
      'Do not only solve |10⟩ → |01⟩. Build the operation that swaps both qubits for any input.',
      'A full SWAP uses three CX gates: one direction, the other direction, then the first direction again.',
    ],
    solutionExplanation:
        'The three-CX pattern performs the SWAP operation for the whole two-qubit register: |00⟩ stays |00⟩, |01⟩ becomes |10⟩, |10⟩ becomes |01⟩, and |11⟩ stays |11⟩.',
    numQubits: 2,
    initialQubitsStateString: '10',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.one()],
      [Complex.zero()],
      [Complex.zero()],
    ],
    validationMode: ValidationMode.unitary,
    targetUnitary: [
      [Complex.one(), Complex.zero(), Complex.zero(), Complex.zero()],
      [Complex.zero(), Complex.zero(), Complex.one(), Complex.zero()],
      [Complex.zero(), Complex.one(), Complex.zero(), Complex.zero()],
      [Complex.zero(), Complex.zero(), Complex.zero(), Complex.one()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Information Flow',
    taskDescription:
        r'What have we actually learned? Create information on either qubit, then route it across the two-qubit system with the three-CX pattern.',
    targetStateExpression: 'Information routed',
    mysteryTitle: 'What have we actually learned?',
    mysteryText:
        'Controlled operations can move, redirect, and reshape information. Build a small circuit where information is created, then routed to the other qubit.',
    discoveryTitle: 'Information Flow',
    discoveryText:
        'The circuit did more than place gates in a row. It created information, then directed it through interactions between qubits. Either mirrored direction shows the same idea.',
    keyInsight:
        'Quantum circuits direct information through interactions between qubits.',
    whyItMatters:
        'Entanglement, GHZ states, phase kickback, and quantum algorithms all depend on information flow.',
    nextMystery: 'Can three qubits become one shared quantum system?',
    hints: [
      'First create information with X on either qubit.',
      'Then use the three-CX routing pattern to move that information to the other qubit. The mirrored direction is valid too.',
    ],
    solutionExplanation:
        'X creates the information, and the three-CX routing pattern moves it across the two-qubit system. The same routing idea works in either direction.',
    numQubits: 2,
    initialQubitsStateString: '00',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
      [Complex.zero()],
    ],
    validationMode: ValidationMode.unitary,
    targetUnitary: [
      [Complex.zero(), Complex.one(), Complex.zero(), Complex.zero()],
      [Complex.zero(), Complex.zero(), Complex.zero(), Complex.one()],
      [Complex.one(), Complex.zero(), Complex.zero(), Complex.zero()],
      [Complex.zero(), Complex.zero(), Complex.one(), Complex.zero()],
    ],
    alternateTargetUnitaries: [
      [
        [Complex.zero(), Complex.zero(), Complex.one(), Complex.zero()],
        [Complex.one(), Complex.zero(), Complex.zero(), Complex.zero()],
        [Complex.zero(), Complex.zero(), Complex.zero(), Complex.one()],
        [Complex.zero(), Complex.one(), Complex.zero(), Complex.zero()],
      ],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Three Qubits',
    taskDescription:
        r'What changes when we add a third qubit? Prepare the full-register outcome \( |111\rangle \).',
    targetStateExpression: '|111⟩',
    mysteryTitle: 'What changes when we add a third qubit?',
    mysteryText:
        'A third qubit widens the state label. Start simply: prepare one complete three-qubit outcome and read it as a whole register pattern.',
    discoveryTitle: 'Three Qubits',
    discoveryText:
        'The state is now a complete register outcome. The meaningful label is the whole pattern |111⟩, not three unrelated symbols.',
    keyInsight: 'A three-qubit register is described by full-system outcomes.',
    whyItMatters: 'Useful quantum algorithms require many qubits.',
    nextMystery: 'Can one observed part constrain the whole register?',
    hints: [
      'Each inactive qubit needs the same simple change.',
      'Use X on all three wires.',
    ],
    solutionExplanation:
        'Each X gate flips one qubit, preparing the full-register outcome |111⟩.',
    numQubits: 3,
    initialQubitsStateString: '000',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.x),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'Shared Information',
    taskDescription:
        r'Can one part of a register constrain all the others? Prepare the globally consistent outcome \( |111\rangle \).',
    targetStateExpression: '|111⟩',
    mysteryTitle: 'Can one part of a register constrain all the others?',
    mysteryText:
        'A three-qubit register can be prepared so every observed part agrees with the whole outcome. If one part is 1, the complete pattern is fixed here.',
    discoveryTitle: 'Shared Information',
    discoveryText:
        'The final register is globally consistent: each qubit agrees with the same full outcome. This prepares the idea of correlations across the entire register.',
    keyInsight: 'A full-register outcome can constrain every qubit together.',
    whyItMatters:
        'Large quantum states are understood through full-system patterns.',
    nextMystery: 'Can all three qubits share the same state?',
    hints: [
      'Q0 is already fixed as the active part of the register.',
      'Use CX from Q0 to each other qubit so the whole register ends in one consistent pattern.',
    ],
    solutionExplanation:
        'The fixed X prepares Q0 as the active part of the register. Two CX gates from Q0 prepare the consistent full-register outcome |111⟩.',
    numQubits: 3,
    initialQubitsStateString: '000',
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.x),
        0,
        0,
        isDeletable: false,
      );
    },
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.one()],
    ],
    validationMode: ValidationMode.unitary,
    targetUnitary: [
      [
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
      ],
      [
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.one(),
      ],
      [
        Complex.one(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
        Complex.zero(),
      ],
    ],
  ),

  ComposerLevel.fromBinaryString(
    title: 'All Together',
    taskDescription:
        r'Can three qubits become one globally constrained system? Prepare \( (|000\rangle + |111\rangle)/\sqrt{2} \).',
    targetStateLabel: '|GHZ+⟩',
    targetStateExpression: '(|000⟩ + |111⟩)/√2',
    mysteryTitle: 'Can three qubits become one globally constrained system?',
    mysteryText:
        'The register may have local uncertainty while still allowing only globally consistent outcomes. Try preparing a state with only |000⟩ and |111⟩ present.',
    discoveryTitle: 'All Together',
    discoveryText:
        'The final state allows only two complete outcomes: |000⟩ and |111⟩. Individual qubits are uncertain, but the full register is tightly structured.',
    keyInsight:
        'Local uncertainty can exist inside a globally consistent structure.',
    whyItMatters: 'This is the first step toward whole-register entanglement.',
    nextMystery: 'Is this structure explained by pairs?',
    hints: [
      'Start by creating a split possibility on one qubit.',
      'Use controlled operations so only the full-register outcomes |000⟩ and |111⟩ remain possible.',
    ],
    solutionExplanation:
        'The first qubit enters a superposition, then CX gates create one three-qubit state whose only allowed full-register outcomes are |000⟩ and |111⟩.',
    numQubits: 3,
    initialQubitsStateString: '000',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    canonicalSolution: CanonicalComposerSolution([
      const CanonicalCircuitStep.single(
        SelectedGateType.hadamard,
        targetQubit: 0,
      ),
      const CanonicalCircuitStep.controlled(
        SelectedGateType.cnot,
        controlQubit: 0,
        targetQubit: 1,
      ),
      const CanonicalCircuitStep.controlled(
        SelectedGateType.cnot,
        controlQubit: 0,
        targetQubit: 2,
      ),
    ]),
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex(math.sqrt1_2, 0)],
    ],
    validationMode: ValidationMode.unitary,
    targetUnitary: _ghzStarPlusTargetUnitary,
  ),

  ComposerLevel.fromBinaryString(
    title: 'Beyond Bell States',
    taskDescription:
        r'Why is a GHZ state not explained by pairs? Prepare \( (|000\rangle + |111\rangle)/\sqrt{2} \).',
    targetStateLabel: '|GHZ+⟩',
    targetStateExpression: '(|000⟩ + |111⟩)/√2',
    mysteryTitle: 'Why is a GHZ state not explained by pairs?',
    mysteryText:
        'Pairwise thinking is not enough here. The important object is the complete three-qubit register and its allowed global outcomes.',
    discoveryTitle: 'GHZ State',
    discoveryText:
        'The state is not a collection of pair relationships. It is one full-register structure with only globally consistent outcomes.',
    keyInsight:
        'GHZ structure cannot be decomposed into separate pair explanations.',
    whyItMatters:
        'Real quantum algorithms manipulate constraints over whole registers.',
    nextMystery: 'What is the full-register rule?',
    hints: [
      'Create a superposition first.',
      'Then use control so the complete register has only the alternatives |000⟩ and |111⟩.',
    ],
    solutionExplanation:
        'A superposition on one qubit is connected to the full register by two CX gates, producing a GHZ state whose structure belongs to all three qubits together.',
    numQubits: 3,
    initialQubitsStateString: '000',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
      Gate.fromIdentifier(SelectedGateType.cnot),
    ],
    solutionFinalVector: [
      [Complex(math.sqrt1_2, 0)],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex.zero()],
      [Complex(math.sqrt1_2, 0)],
    ],
    validationMode: ValidationMode.unitary,
    targetUnitary: _ghzStarPlusTargetUnitary,
  ),

  ConceptCheckLevel(
    title: 'One System, Three Qubits',
    badgeLabel: 'Chapter Synthesis Check',
    taskDescription:
        r'A GHZ state has already been prepared: \( (|000\rangle + |111\rangle)/\sqrt{2} \). What does this state mean?',
    conceptIntro:
        'This time the circuit construction is finished. Focus on the state itself: a GHZ state is a rule over the whole register, not a pattern to build again.',
    mysteryTitle: 'What have we actually discovered?',
    mysteryText:
        'The register is already in a GHZ state. The question is not which gate comes next, but which full-register outcomes the state allows.',
    discoveryTitle: 'One System, Three Qubits',
    discoveryText:
        'The three qubits form one global constraint system. GHZ is not a circuit pattern by itself: it is a restriction on the entire state space of the register.',
    keyInsight:
        'GHZ is a coherent superposition of the whole register; in the Z basis it allows only 000 or 111.',
    whyItMatters:
        'Large-scale quantum computation relies on thinking about whole systems rather than isolated qubits or pairs.',
    nextMystery: 'Can a full-register constraint carry hidden information?',
    hints: [
      'Read the state as a statement about complete register outcomes.',
      'Only |000⟩ and |111⟩ have non-zero amplitude in this GHZ state.',
    ],
    solutionExplanation:
        'The GHZ state is a global state-space constraint. The allowed measurement outcomes are |000⟩ and |111⟩; mixed outcomes such as |001⟩ or |010⟩ are forbidden because their amplitudes are zero.',
    options: [
      'Only the full-register outcomes |000⟩ and |111⟩ are allowed; mixed outcomes are forbidden.',
      'Each qubit independently has a 50% chance of being 0 or 1, so all eight outcomes are possible.',
      'Q0 is entangled with Q1, and Q2 is a separate qubit that can be measured independently.',
      'The state means information moved from Q0 through Q1 to Q2.',
    ],
    correctOptionIndex: 0,
  ),
];

ComposerLevel _chapter4InterferenceFinale() {
  return ComposerLevel.fromBinaryString(
    title: 'What Is Interference?',
    taskDescription:
        r'The circuit already created and phase-marked two paths. Add the final gate that turns the hidden phase into \( |1\rangle \).',
    targetStateExpression: '|1⟩',
    mysteryTitle: 'What have we actually discovered?',
    mysteryText:
        'The pre-built H→Z has prepared |−⟩. One final basis change can make that hidden phase show up as a visible measurement result.',
    discoveryTitle: 'Interference',
    discoveryText:
        'Interference happened when the final H recombined the phase-marked paths. The |0⟩ outcome cancelled, the |1⟩ outcome reinforced, and the hidden phase became visible.',
    keyInsight:
        'Interference turns hidden phase differences into visible probability changes.',
    whyItMatters:
        'Quantum algorithms use this pattern to make useful hidden structure measurable.',
    nextMystery: 'Can two qubits become one quantum system?',
    hints: [
      'The pre-built gates already created |−⟩.',
      'Use H to recombine the paths and reveal the phase as |1⟩.',
    ],
    solutionExplanation:
        'The pre-built H creates two paths and Z changes their relative phase. The final H recombines them, making |0⟩ cancel and |1⟩ survive.',
    numQubits: 1,
    initialQubitsStateString: '0',
    availableGates: [
      Gate.fromIdentifier(SelectedGateType.hadamard),
    ],
    solutionFinalVector: [
      [Complex.zero()],
      [Complex.one()],
    ],
    preInsertedGates: (QuantumCircuit circuit) {
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.hadamard),
        0,
        0,
        isDeletable: false,
      );
      circuit.insertSinglePlacedGateAt(
        Gate.fromIdentifier(SelectedGateType.z),
        1,
        0,
        isDeletable: false,
      );
    },
  );
}

// Compatibility view only. Domain-aware callers use the maps below.
final List<QQLevel> allQQLevels = [
  ...journeyLessons,
  ...historicalMasteryActivities
];
final List<QQLevel> journeyLessons = _consolidatedQQLevels();
final List<QQLevel> historicalMasteryActivities = [
  for (final entry in _authoredQQLevels.sublist(0, 54).indexed)
    _attachCanonical(
        _withMasteryMetadata(entry.$2, entry.$1),
        ProgressionRules.legacyMasteryFirstId + entry.$1,
        NumericActivityDomain.historicalMastery),
];

class NumericActivityCatalogue {
  NumericActivityCatalogue(
      {required Map<int, QQLevel> journey,
      required Map<int, QQLevel> historicalMastery})
      : journey = Map.unmodifiable(journey),
        historicalMastery = Map.unmodifiable(historicalMastery);
  final Map<int, QQLevel> journey;
  final Map<int, QQLevel> historicalMastery;
  QQLevel? lookup(int id, NumericActivityDomain domain) =>
      (domain == NumericActivityDomain.journey
          ? journey
          : historicalMastery)[id];
}

final numericActivityCatalogue = NumericActivityCatalogue(
  journey: {for (final entry in journeyLessons.indexed) entry.$1 + 1: entry.$2},
  historicalMastery: {
    for (final entry in historicalMasteryActivities.indexed)
      ProgressionRules.legacyMasteryFirstId + entry.$1: entry.$2
  },
);
QQLevel? getJourneyLessonById(int id) =>
    numericActivityCatalogue.lookup(id, NumericActivityDomain.journey);
QQLevel? getHistoricalMasteryById(int id) => numericActivityCatalogue.lookup(
    id, NumericActivityDomain.historicalMastery);

QQLevel _attachCanonical(
    QQLevel level, int historicalId, NumericActivityDomain domain) {
  // This solution table belongs to the frozen combined catalogue. New Journey
  // lessons must author their own solution, never inherit legacy Mastery61+.
  if (domain == NumericActivityDomain.journey &&
      historicalId > ProgressionRules.historicalJourneyCount) return level;
  if (level is! ComposerLevel || level.canonicalSolution != null) return level;
  final canonical = canonicalComposerSolutionCatalog[historicalId];
  return canonical == null ? level : _withCanonicalSolution(level, canonical);
}

List<QQLevel> _consolidatedQQLevels() {
  final chapter1Information = _authoredQQLevels.sublist(83, 88);
  final chapter2HiddenChange = _authoredQQLevels.sublist(88, 93);
  final chapter3Superposition = _authoredQQLevels.sublist(93, 98);
  final chapter4Interference = [
    ..._authoredQQLevels.sublist(54, 58),
    _chapter4InterferenceFinale(),
  ];
  final chapter5Entanglement = _authoredQQLevels.sublist(98, 103);
  final chapter6InformationFlow = _authoredQQLevels.sublist(103, 108);
  // TODO Chapter 7 readiness check:
  // Validate GHZ introduction does not reuse SWAP routing mechanics.
  // Ensure entanglement scaling is conceptually distinct from Chapter 5.
  // Avoid overlapping incorrectly with Chapter 3 superposition foundations and
  // Chapter 4 interference concepts.
  final chapter7GhzStates = _authoredQQLevels.sublist(108, 113);
  final chapter8PhaseKickback = _authoredQQLevels.sublist(58, 63);
  final chapter9OracleThinking = _authoredQQLevels.sublist(63, 68);
  final chapter10AmplitudeAmplification = _authoredQQLevels.sublist(68, 73);
  final chapter11GroverLoopIntuition = _authoredQQLevels.sublist(73, 78);
  final chapter12QuantumAlgorithmStructure = _authoredQQLevels.sublist(78, 83);
  final levels = <QQLevel>[
    ...chapter1Information,
    ...chapter2HiddenChange,
    ...chapter3Superposition,
    ...chapter4Interference,
    ...chapter5Entanglement,
    ...chapter6InformationFlow,
    ...chapter7GhzStates,
    ...chapter8PhaseKickback,
    ...chapter9OracleThinking,
    ...chapter10AmplitudeAmplification,
    ...chapter11GroverLoopIntuition,
    ...chapter12QuantumAlgorithmStructure,
    ...chapter13Lessons,
    ...chapter14Lessons,
  ];
  return levels.indexed
      .map((entry) => _attachCanonical(
          entry.$2, entry.$1 + 1, NumericActivityDomain.journey))
      .toList(growable: false);
}

ComposerLevel _withCanonicalSolution(
  ComposerLevel level,
  CanonicalComposerSolution canonicalSolution,
) =>
    ComposerLevel(
      title: level.title,
      taskDescription: level.taskDescription,
      conceptIntro: level.conceptIntro,
      solutionExplanation: level.solutionExplanation,
      hints: level.hints,
      targetStateLabel: level.targetStateLabel,
      targetStateExpression: level.targetStateExpression,
      mysteryTitle: level.mysteryTitle,
      mysteryText: level.mysteryText,
      discoveryTitle: level.discoveryTitle,
      discoveryText: level.discoveryText,
      keyInsight: level.keyInsight,
      whyItMatters: level.whyItMatters,
      nextMystery: level.nextMystery,
      conceptsUsed: level.conceptsUsed,
      difficulty: level.difficulty,
      relatedDiscoveryTitles: level.relatedDiscoveryTitles,
      numQubits: level.numQubits,
      initialQubitsStateStr: level.initialQubitsStateStr,
      initialQubitsState: level.initialQubitsState,
      availableGates: level.availableGates,
      solutionFinalVector: level.solutionFinalVector,
      validationMode: level.validationMode,
      targetUnitary: level.targetUnitary,
      alternateTargetUnitaries: level.alternateTargetUnitaries,
      canonicalSolution: canonicalSolution,
      preInsertedGates: level.preInsertedGates,
      minimumLearnerGates: level.minimumLearnerGates,
    );

QQLevel _withMasteryMetadata(QQLevel level, int challengeIndex) {
  final concepts = _masteryConceptsFor(challengeIndex);
  final difficulty = _masteryDifficultyFor(challengeIndex);
  final relatedDiscoveries = _masteryRelatedDiscoveriesFor(challengeIndex);

  switch (level) {
    case ComposerLevel():
      return ComposerLevel(
        title: level.title,
        taskDescription: level.taskDescription,
        conceptIntro: level.conceptIntro,
        solutionExplanation: level.solutionExplanation,
        hints: level.hints,
        targetStateLabel: level.targetStateLabel,
        targetStateExpression: level.targetStateExpression,
        mysteryTitle: level.mysteryTitle,
        mysteryText: level.mysteryText,
        discoveryTitle: level.discoveryTitle,
        discoveryText: level.discoveryText,
        keyInsight: level.keyInsight,
        whyItMatters: level.whyItMatters,
        nextMystery: level.nextMystery,
        conceptsUsed: concepts,
        difficulty: difficulty,
        relatedDiscoveryTitles: relatedDiscoveries,
        numQubits: level.numQubits,
        initialQubitsStateStr: level.initialQubitsStateStr,
        initialQubitsState: level.initialQubitsState,
        availableGates: level.availableGates,
        solutionFinalVector: level.solutionFinalVector,
        validationMode: level.validationMode,
        targetUnitary: level.targetUnitary,
        alternateTargetUnitaries: level.alternateTargetUnitaries,
        canonicalSolution: level.canonicalSolution,
        preInsertedGates: level.preInsertedGates,
        minimumLearnerGates: level.minimumLearnerGates,
      );
    case ConceptCheckLevel():
      return ConceptCheckLevel(
        title: level.title,
        taskDescription: level.taskDescription,
        conceptIntro: level.conceptIntro,
        solutionExplanation: level.solutionExplanation,
        hints: level.hints,
        mysteryTitle: level.mysteryTitle,
        mysteryText: level.mysteryText,
        discoveryTitle: level.discoveryTitle,
        discoveryText: level.discoveryText,
        keyInsight: level.keyInsight,
        whyItMatters: level.whyItMatters,
        nextMystery: level.nextMystery,
        conceptsUsed: concepts,
        difficulty: difficulty,
        relatedDiscoveryTitles: relatedDiscoveries,
        options: level.options,
        correctOptionIndex: level.correctOptionIndex,
        badgeLabel: level.badgeLabel,
      );
    case McqLevel():
      return McqLevel(
        title: level.title,
        taskDescription: level.taskDescription,
        conceptIntro: level.conceptIntro,
        solutionExplanation: level.solutionExplanation,
        hints: level.hints,
        mysteryTitle: level.mysteryTitle,
        mysteryText: level.mysteryText,
        discoveryTitle: level.discoveryTitle,
        discoveryText: level.discoveryText,
        keyInsight: level.keyInsight,
        whyItMatters: level.whyItMatters,
        nextMystery: level.nextMystery,
        conceptsUsed: concepts,
        difficulty: difficulty,
        relatedDiscoveryTitles: relatedDiscoveries,
        options: level.options,
        correctOptionIndex: level.correctOptionIndex,
      );
    case FillTheGateLevel():
      return FillTheGateLevel(
        title: level.title,
        taskDescription: level.taskDescription,
        conceptIntro: level.conceptIntro,
        solutionExplanation: level.solutionExplanation,
        hints: level.hints,
        mysteryTitle: level.mysteryTitle,
        mysteryText: level.mysteryText,
        discoveryTitle: level.discoveryTitle,
        discoveryText: level.discoveryText,
        keyInsight: level.keyInsight,
        whyItMatters: level.whyItMatters,
        nextMystery: level.nextMystery,
        conceptsUsed: concepts,
        difficulty: difficulty,
        relatedDiscoveryTitles: relatedDiscoveries,
        numQubits: level.numQubits,
        initialQubitsStateString: level.initialQubitsStateString,
        preBuiltGates: level.preBuiltGates,
        correctGate: level.correctGate,
        options: level.options,
        solutionFinalVector: level.solutionFinalVector,
      );
    case CircuitReadingLevel():
      return CircuitReadingLevel(
        title: level.title,
        taskDescription: level.taskDescription,
        conceptIntro: level.conceptIntro,
        solutionExplanation: level.solutionExplanation,
        hints: level.hints,
        mysteryTitle: level.mysteryTitle,
        mysteryText: level.mysteryText,
        discoveryTitle: level.discoveryTitle,
        discoveryText: level.discoveryText,
        keyInsight: level.keyInsight,
        whyItMatters: level.whyItMatters,
        nextMystery: level.nextMystery,
        conceptsUsed: concepts,
        difficulty: difficulty,
        relatedDiscoveryTitles: relatedDiscoveries,
        numQubits: level.numQubits,
        initialQubitsStateString: level.initialQubitsStateString,
        circuit: level.circuit,
        options: level.options,
        correctOptionIndex: level.correctOptionIndex,
      );
    case MeasurementLabLevel():
      return MeasurementLabLevel(
        title: level.title,
        taskDescription: level.taskDescription,
        conceptIntro: level.conceptIntro,
        solutionExplanation: level.solutionExplanation,
        hints: level.hints,
        mysteryTitle: level.mysteryTitle,
        mysteryText: level.mysteryText,
        discoveryTitle: level.discoveryTitle,
        discoveryText: level.discoveryText,
        keyInsight: level.keyInsight,
        whyItMatters: level.whyItMatters,
        nextMystery: level.nextMystery,
        conceptsUsed: concepts,
        difficulty: difficulty,
        relatedDiscoveryTitles: relatedDiscoveries,
        numQubits: level.numQubits,
        initialQubitsStateString: level.initialQubitsStateString,
        preBuiltCircuit: level.preBuiltCircuit,
        requiredMeasurements: level.requiredMeasurements,
      );
  }
}

List<String> _masteryConceptsFor(int index) {
  if (index <= 4) {
    return const ['Information', 'Reversibility', 'State Transformations'];
  }
  if (index <= 12) {
    return const ['Superposition', 'Hidden Change', 'Phase Information'];
  }
  if (index <= 20) {
    return const ['Control', 'Information Flow', 'Reversibility'];
  }
  if (index <= 26) {
    return const ['Superposition', 'Entanglement', 'Interference'];
  }
  if (index <= 31) {
    return const ['Interference', 'Phase Information', 'Information Flow'];
  }
  if (index <= 34) {
    return const [
      'Control',
      'Information Flow',
      'Role Separation in Quantum Algorithms'
    ];
  }
  if (index <= 38) {
    return const ['Entanglement', 'GHZ State', 'One System, Three Qubits'];
  }
  if (index <= 45) {
    return const ['Hidden Change', 'Superposition', 'State Transformations'];
  }
  if (index <= 47) {
    return const [
      'Superposition',
      'Entanglement',
      'Quantum Algorithm Structure'
    ];
  }
  if (index <= 49) {
    return const ['Superposition', 'Entanglement', 'Amplitude Amplification'];
  }
  if (index <= 51) {
    return const ['State Transformations', 'Superposition', 'Reversibility'];
  }
  return const ['Circuit Reading', 'Superposition', 'Entanglement'];
}

String _masteryDifficultyFor(int index) {
  if (index <= 12) return 'Beginner';
  if (index <= 31) return 'Intermediate';
  if (index <= 45) return 'Advanced';
  return 'Expert';
}

List<String> _masteryRelatedDiscoveriesFor(int index) {
  return _masteryConceptsFor(index)
      .where(notebookEntriesByDiscoveryTitle.containsKey)
      .toList(growable: false);
}

int numberOfLevels = allQQLevels.length;

// Helper to get a level by ID
// Frozen compatibility lookup. Never use this to route a new Journey lesson.
QQLevel? getQQLevelById(int id) => id <= ProgressionRules.historicalJourneyCount
    ? getJourneyLessonById(id)
    : getHistoricalMasteryById(id);

ComposerLevel getComposerAsLevel(int numQubits) {
  return createSandboxComposerLevel(numQubits);
}

// Chapter structure rule:
// - The last level of each chapter should be a ConceptCheckLevel when the goal
//   is synthesis or interpretation rather than another construction puzzle.
// - The second-to-last level should carry the final gameplay synthesis.
// - Concept checks are first-class chapter components, not legacy quiz screens.
final List<QQLevelsCategory> journeyChapters = [
  QQLevelsCategory(
    groupName: 'Chapter 1 - Information',
    from: 0,
    to: 4,
    categoryIntro:
        'Begin with the first mystery: what is a qubit? This chapter treats gates as tools for investigating information, not as vocabulary to memorize.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 2 - Hidden Change',
    from: 5,
    to: 9,
    categoryIntro:
        'Not every quantum change shows up in measurement right away. This chapter follows the first hidden trail from invisible changes to phase.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 3 - Superposition',
    from: 10,
    to: 14,
    categoryIntro:
        'A qubit is not limited to ordinary 0-or-1 behavior. This chapter lets learners discover states that hold multiple possibilities at once.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 4 - Interference',
    from: 15,
    to: 19,
    categoryIntro:
        'Phase can feel invisible because measurement probabilities do not always change right away. This chapter follows the trail from hidden phase to interference.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 5 - Entanglement',
    from: 20,
    to: 24,
    categoryIntro:
        'Two qubits can be more than two independent objects. This chapter introduces correlation, Bell states, and the first true multi-qubit quantum phenomenon.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 6 - Information Flow',
    from: 25,
    to: 29,
    categoryIntro:
        'Controlled operations let information influence, transfer, and route through a quantum system. This chapter prepares learners for larger shared states.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 7 - GHZ States',
    from: 30,
    to: 34,
    categoryIntro:
        'Entanglement is not limited to pairs. This chapter widens the learner\'s view from two-qubit connections to a shared three-qubit quantum system.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 8 - Phase Kickback',
    from: 35,
    to: 39,
    categoryIntro:
        'Phase kickback is the hidden mechanism that lets controlled operations write information into phase, then reveal it through interference.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 9 - Oracle Thinking',
    from: 40,
    to: 44,
    categoryIntro:
        'An oracle is a black-box function. This chapter treats a circuit as a hidden rule that classifies inputs as valid or invalid without directly revealing the answer.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 10 - Amplitude Amplification',
    from: 45,
    to: 49,
    categoryIntro:
        'Amplitude amplification reshapes probability so a known valid state becomes more likely to be measured.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 11 - Grover Loop Intuition',
    from: 50,
    to: 54,
    categoryIntro:
        'Grover is an iterative computational pattern: repeated oracle and amplification abstractions increase the probability of success.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 12 - Quantum Algorithm Structure',
    from: 55,
    to: 59,
    categoryIntro:
        'Step back and unify the last three abstractions into a meta-level algorithm model: define valid solutions, bias toward them, and iterate the structure.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 13 - Building and Stopping Quantum Search',
    from: 60,
    to: 65,
    categoryIntro: 'Turn a phase mark into an observable search result.',
  ),
  QQLevelsCategory(
    groupName: 'Chapter 14 - Conditional Quantum Logic',
    from: 66,
    to: 70,
    categoryIntro:
        'How can a circuit evaluate a condition without measuring the information it acts on? Controlled phases, multi-controlled X and phase kickback become a reusable oracle.',
  ),
];

final historicalMasteryGroup = QQLevelsCategory(
  groupName: 'Mastery Challenges',
  from: 60,
  to: 113,
  categoryIntro:
      'Independent challenges for testing, combining, and reinforcing quantum concepts through practice.',
  phaseTitle: 'Mastery Challenges',
  phasePurpose: 'Concept Integration',
  isMasteryPhase: true,
);

// Mastery is a distinct section, never a Journey chapter identity.
final List<QQLevelsCategory> groupedLevels = [
  ...journeyChapters,
  historicalMasteryGroup
];
QQLevelsCategory? journeyChapterForLesson(int id) {
  for (final chapter in journeyChapters) {
    if (id >= chapter.from + 1 && id <= chapter.to + 1) return chapter;
  }
  return null;
}

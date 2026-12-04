# Qubit Quest v2.7: scientific conventions

Status: **authoritative from v2.7 M1.** This guide consolidates two documents into one reference for simulation, visualisation, persistence, import/export and authored content:

- `docs/qubit_ordering.md` (register order);
- `docs/v2.6/V26_NOTATION_GUIDE.md` (presentation).

Both remain valid. Where this guide adds a rule, the rule is new; where it restates one, the older document is the original source. Every statement below is backed by the code reference given next to it, and the formulas are checked by `test/v27_m1_execution_trace_test.dart`.

## 1. Qubits, wires and basis ordering

| Rule | Detail | Code |
|---|---|---|
| Wire order | q0 is the **top** wire; q(n−1) is the bottom wire | `QuantumCircuit.placedGates[q]` |
| Ket order | Basis kets are written \|q(n−1) … q1 q0⟩. q0 is the **rightmost** character. | `docs/qubit_ordering.md` |
| Index | Amplitude index i = Σ bit(qk)·2^k, so q0 is the least-significant bit. Example: \|101⟩ is index 5 (q2 = 1, q0 = 1). | `CircuitExecutor._apply` (`1 << op.target`) |
| Authored binary strings | `initialQubitsStateStr`, `ComposerLevel.fromBinaryString` and similar strings are most-significant first. "10" means q1 = 1, q0 = 0. | `qq_level.dart` |
| Classical register | c0 is the least-significant bit. Labels put the highest bit on the left; an unwritten bit is `?`. | `ClassicalState.label`, `ClassicalReadout` |
| Final-state sampling labels | q(n−1) … q0, the same as kets | `ClassicalReadout.finalState` |

Consequence: on |00⟩, X(q0) gives |01⟩, and CX(q0 → q1) maps |01⟩ to |11⟩.

## 2. Matrices, tensor products and composition order

- **System operators** are Q(n−1) ⊗ … ⊗ Q1 ⊗ Q0, so q0 is the rightmost tensor factor. In the column builder, a later (higher) qubit's operator is tensored on the left: `gateSystemMatrix.tensorProduct(columnOverallMatrix)` in `QuantumCircuit._calculateColumnMatrix`.
- **Column composition:** U_total = U_col(N−1) ⋯ U_col(1) U_col(0). Time runs left to right on the canvas and right to left in a product (`getOverallCircuitMatrix`).
- **Operations in one column** act on disjoint qubits. They commute, so their order inside the column does not change the column result. It does change *operation-level* intermediate states. The program orders them by restored order, then by topmost qubit (`CircuitProgram.fromCircuit`), and the execution trace (§9) follows that order.
- **Local gate matrices** use the local order |control, target⟩ (or |c1, c2, target⟩). Any text that shows a local matrix must say so, because it can differ from register order. Example: with control q0 and target q1, the register ket |q1 q0⟩ = |01⟩ is the local |10⟩.
- **Controlled operations:** one kernel. It applies a 2×2 target operator in every basis component whose controls are all 1 (`QuantumMatrix.controlled`, and the executor's masked pair update). CX/CCX/MCX use X, CY uses Y, CZ uses Z (`QuantumMatrix.targetOperatorFor`, v2.7 M1).
- **Large operators** (MCX, k ≥ 3) are described by their rule, t ↦ t ⊕ (c₁⋯cₖ), not by a 2ⁿ × 2ⁿ matrix.
- **Written products** read right to left: in (I⊗S) CX (I⊗S†), S† acts first.

## 3. Gate definitions

All gate matrices are below. They are the only definitions; every surface obtains them through `QuantumMatrix` (`quantum_matrix.dart`).

| Gate | Matrix (basis \|0⟩, \|1⟩) |
|---|---|
| H | (1/√2)[[1, 1], [1, −1]] |
| X | [[0, 1], [1, 0]] |
| Y | [[0, −i], [i, 0]] |
| Z | [[1, 0], [0, −1]] |
| S | [[1, 0], [0, i]] |
| T | [[1, 0], [0, e^{iπ/4}]] |
| Rx(θ) | [[cos θ/2, −i sin θ/2], [−i sin θ/2, cos θ/2]] = e^{−iθX/2} |
| Ry(θ) | [[cos θ/2, −sin θ/2], [sin θ/2, cos θ/2]] = e^{−iθY/2} |
| Rz(θ) | [[e^{−iθ/2}, 0], [0, e^{iθ/2}]] = e^{−iθZ/2} |

### Rotations

- θ is in radians and the sign is right-handed: a positive θ turns the Bloch vector anticlockwise about the axis, seen from its positive end (`BlochProjection` is right-handed since M12B).
- Rotations have period 4π as matrices: Rz(2π) = −I. On the Bloch sphere the period is 2π, because the global phase is invisible there.
- Rz(θ) and the phase gate P(θ) = diag(1, e^{iθ}) differ only by the global phase e^{−iθ/2}. In particular, S = e^{iπ/4} Rz(π/2) and T = e^{iπ/8} Rz(π/4). Qubit Quest has no separate P gate.
- Angle labels use fractions of π with π in the numerator: `π/2`, `3π/4`, `−π/4`.

## 4. Complex amplitudes

- Amplitudes are stored as IEEE double pairs (re, im). They are never rounded or canonicalised in the model.
- The executor normalises after every operation (tolerance 1e-6; `CircuitExecutor.normTolerance`).
- `ExecutionSnapshot` keeps the executor's values verbatim: its phase helpers give arg(a) in (−π, π] and return null for a zero amplitude, whose phase is undefined.
- Display follows `V26_NOTATION_GUIDE.md` §2–§3:
  - symbolic only when reliably exact;
  - otherwise four decimals;
  - the imaginary unit is placed unambiguously (`i/√2`, never `1/√2i`);
  - negative terms are written as subtraction.

## 5. Global and relative phase

- **Global phase** multiplies every amplitude by e^{iγ}. No measurement can detect it, and no Bloch position or probability depends on it.
  - It is still **kept** in every state Qubit Quest shows: −|1⟩ is shown as −|1⟩, and Rz(π/2)|+⟩ keeps its e^{−iπ/4}.
  - "Global phase as written" (Bloch Explorer) is the phase of the first non-zero amplitude, which is a convention.
- **Relative phase** arg(a_j) − arg(a_i) is physical. It is independent of the global phase and undefined when either amplitude is zero (`ExecutionSnapshot.relativePhase`). |+⟩ and |−⟩ have equal Z-basis probabilities but a relative phase of π.
- **Validation:** `ComposerLevel.evaluateCircuit` compares the final state **exactly** (1e-9) in the default `finalState` mode. Only `ValidationMode.physicalState` accepts a match up to global phase, and the `unitary` mode compares operators exactly. Authored targets must state which comparison they intend.

## 6. Exact versus approximate values

| Value | Nature | Rule |
|---|---|---|
| State amplitudes, Born probabilities, `exactDistribution` | Exact up to floating-point rounding (≈1e-15 per operation) | Label "exact" or "probability" |
| Shot counts, observed frequencies | Sampled (random) | Label "observed"; never present as a probability |
| Displayed decimals | Rounded to four places | Use ≈ when a rounded value stands for an exact one (M11G) |
| Named-state equality ("this is \|Φ⁺⟩") | Exact-only | Claim it only within tolerance of the exact state |

Tests compare amplitudes with tolerances of 1e-10 to 1e-12, never with `==`.

## 7. Measurement and collapse

- **Basis:** only Z-basis (computational) measurement exists as a circuit operation (`MeasureZOperation`). X and Y measurement in the Bloch Explorer are a basis change (H; H·S†) followed by a Z measurement.
- **Born rule:** P(q = b) = Σ |a_i|² over the indices whose bit q equals b (`_outcomeMasses`).
- **Collapse:** the state becomes P_b|ψ⟩/√p_b over the **whole register** (`_project`). Measuring one half of a Bell pair therefore fixes the other half in the recorded state.
- **Classical write:** each outcome is written into the operation's classical bit. If several measurements share a bit, the last write wins (`sharedBits`).
- **Randomness:** an outcome is drawn only when both outcomes have non-zero probability. A certain measurement consumes no draw (`_sampleOutcome`). A seeded executor therefore reproduces a run exactly.
- **Irreversibility:** stepping backward past a measurement means returning to the *recorded* pre-measurement state (`CircuitExecutionTrace`). It is never computed by inverting the measurement.
- **Results vocabulary:**
  - **Run once** shows one outcome and the conditional state of *that* run.
  - **Shots** show counts only, never a state.
  - The exact distribution follows every branch, weighted by its probability (`V26_MEASUREMENT_RESULTS.md`).
- **Not implemented:** mid-circuit classical control (conditional gates), reset and measurement in other bases as circuit operations. A future measurement-aware timeline must say so instead of implying them.

## 8. Pure states, entanglement and reduced states

- Every state the simulator holds is a **pure** state vector |ψ⟩ of the whole register. There are no density matrices and no noise.
- **Product vs entangled:** a two-qubit pure state is a product state iff its coefficient matrix A with entries a_{q1 q0} has rank 1 (equivalently a₀₀a₁₁ = a₀₁a₁₀).
  - A Z-basis correlation alone does **not** establish entanglement (notation guide §6).
  - Name the basis in any correlation statement.
- **Reduced state:** the state of one qubit of an entangled pure state is mixed. It is described by a reduced density matrix (partial trace), and its Bloch vector lies **inside** the sphere. Qubit Quest does **not** compute or draw reduced states.
  - The Composer Bloch tab and the Explorer show a Bloch sphere only for a one-qubit register. The boundary is documented in M8.
  - "Reduced state", "mixed state" and "Bloch vector inside the sphere" are reserved terms: use them only when that feature exists or when explaining that it does not.
- **Wording to avoid:**
  - "the state of q1" for an entangled register;
  - "the qubit is in both states";
  - calling a sampled frequency a probability.

## 9. Execution traces (v2.7 M1)

- `CircuitExecutor.trace(program)` records `snapshots[0]` (the input state, before any operation) and one snapshot after each operation, in program order. `columnSteps` marks the state after each occupied column.
- A unitary program's trace is deterministic.
- A measured program's trace is one trajectory. Each measurement records:
  - its outcome;
  - its conditional probability;
  - whether the outcome was drawn or chosen (`forcedOutcomes`).

  `trajectoryProbability` is the product of those probabilities.
- The final snapshot equals `runShot` for the same outcomes. For unitary programs it equals `QuantumCircuit.runSimulation` (the matrix product) to within 1e-10.

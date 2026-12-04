# Qubit Quest v2.7: execution architecture

Labels: **[Implemented M1]** is code in this milestone, **[Existing]** was already in v2.6, and **[Proposed]** needs approval in a later milestone.

## 1. Existing engines [Existing]

Qubit Quest has two ways of evaluating a circuit. They agree, and the agreement is tested.

| Engine | Where | What it computes | Used by |
|---|---|---|---|
| **Matrix engine** | `QuantumCircuit.getOverallCircuitMatrix` / `runSimulation` | The 2ⁿ×2ⁿ unitary column by column (tensor products of per-gate matrices), then U·ψ₀ | `currentState` for every unmeasured circuit; `evaluateCircuit`; operator-matrix views; `unitary` validation |
| **State-vector executor** | `CircuitExecutor` on an immutable `CircuitProgram` | Applies each operation to the amplitude vector in place (masked 2×2 pair update), with Born-rule measurement and projection | Run once, shots, `exactDistribution`, the conditional state, measured circuits |

Both engines take their 2×2 operators from `QuantumMatrix`. Since M1 they go through one mapping, `QuantumMatrix.targetOperatorFor`.

The executor's agreement with the matrix engine is tested twice:

- `circuit_executor_test` ("fixture execution matches existing complete operator");
- `v27_m1_execution_trace_test` ("agreement with the existing simulator").

`CircuitProgram` is the immutable execution snapshot of a circuit:

- operations in execution order;
- columns non-decreasing;
- same-column operations disjoint;
- validated on construction.

It is also the persisted schema-2 payload (`SandboxProgramSnapshot`).

## 2. Decision: the timeline is an executor trace [Implemented M1]

**Decision.** Intermediate states come from the state-vector executor, recorded once per operation. There is no second simulator, and no prefix-matrix recomputation.

| Option | Verdict |
|---|---|
| A. Prefix unitaries from the matrix engine (U_k⋯U_0 ψ₀ for each k) | Rejected. It costs O(columns × 4ⁿ) memory and time, has no measurement semantics, and works only at column granularity. |
| B. A new step simulator | Rejected. It would be a second engine to keep in agreement (the M1 brief forbids it). |
| **C. Record the executor's own loop** | **Chosen.** It uses the same kernel, projection, normalisation, random draws and validation as `runShot`. Cost: O(ops × 2ⁿ) memory, at most 10 qubits under the existing budget. |

Implementation:

- `CircuitExecutor.trace(program, {forcedOutcomes})` (`lib/models/circuit_executor.dart`) runs the same loop as `runShot` and records a snapshot after every operation.
- The outcome draw is now one helper, `_sampleOutcome`, shared with `runShot`. It still draws only when both outcomes are possible, so seeded runs and existing tests are unchanged.

## 3. Model [Implemented M1]

`lib/models/circuit_execution_trace.dart`

```text
CircuitExecutionTrace
  program                  the executed CircuitProgram (immutable)
  snapshots[0..N]          [0] = initial state; [k] = after k operations
  columnSteps              per occupied column: column, firstOperationIndex, snapshotIndex
  afterColumn(c)           snapshot after circuit column c (null if that column is empty)
  isUnitary                program has no measurement
  isDeterministic          no measurement in this trajectory had two possible outcomes
  deterministicPrefixLength  operations before the first measurement
  trajectoryProbability    product of the measurement-outcome probabilities
  cursor()                 → ExecutionCursor

ExecutionSnapshot
  index, operation?, measurement? (RecordedMeasurement), classicalState, trajectoryProbability
  amplitude(i), amplitudes, probability(i), probabilities, phase(i), relativePhase(i, j),
  probabilityOfOne(qubit)

RecordedMeasurement   outcome, probability, wasForced, wasCertain

ExecutionCursor (immutable value)
  index, snapshot, atStart, atEnd
  stepForward / stepBackward      by operation
  nextColumn / previousColumn     by column
  toStart / toEnd / seek(i)       all clamped to the trace
```

What the brief required, and where each item is met:

| Requirement | Met by |
|---|---|
| Initial state | `snapshots[0]` / `initial` |
| Intermediate states | `snapshots[k]` |
| Operation-by-operation | `snapshots`, `stepForward` / `stepBackward` |
| Column-by-column | `columnSteps`, `afterColumn`, `nextColumn` / `previousColumn` |
| Forward and backward | `ExecutionCursor` (immutable; a UI holds one value) |
| Playback and pause | **Not in the model.** Playback is a UI timer that advances a cursor; M2 owns it. The cursor makes pause and resume trivial, because the cursor value *is* the paused state. |
| Probabilities | `probability`, `probabilities`, `probabilityOfOne` |
| Complex amplitudes, relative phase | `amplitude`, `phase`, `relativePhase`; global phase kept verbatim |
| Measurement-aware execution | Trajectories with recorded outcomes; `forcedOutcomes` for a chosen branch |

## 4. Deterministic evolution vs stochastic trajectories

- **Unitary programs** produce exactly one trace. It is reproducible and safe to cache by program.
- **Measured programs** produce one trajectory per run:
  - **Sampled:** `trace(program)` draws outcomes as `runShot` does. With the same seeded random source, it reproduces the shot exactly; this is tested.
  - **Chosen:** `trace(program, forcedOutcomes: [b₀, b₁, …])` follows one branch. It needs one value per measurement, in execution order. Forcing a zero-probability outcome throws `CircuitExecutionException`. This is the foundation for "what if the outcome were 1?" inspection and for showing every branch of the exact distribution.
- `deterministicPrefixLength` marks the operations that every trajectory shares. A UI can show them without saying "this run".

**Backward navigation through a measurement** returns the recorded pre-measurement snapshot. Measurement is not invertible: the model never "un-measures", and a cursor never re-draws. A new run means a new trace.

## 5. What a timeline UI must not imply [Proposed, M2 guidance]

- **A trajectory is not the distribution.** After a measurement, label the state "in this run" and show the outcome's probability.
- **Shots have no single state.** A shots result must never be paired with a trace state.
- **The order inside a column is an implementation order.** An operation-level step inside a column should be labelled as such, or a UI may choose column granularity only.
- **Every column-level state is physical.** Operation-level states within a column are also valid states, because the operations commute.

## 6. Limits and performance

- The budget is the executor's own (`maxQubits` 10, `maxWork` 10⁷). A trace stores (ops + 1)·2ⁿ complex pairs. At 5 qubits and 100 operations that is about 3,200 pairs, which is small.
- Floating point: snapshots are not re-normalised for display, and the executor's per-step normalisation keeps drift below 1e-12 in the tests.
- Not supported (as in v2.6): classically controlled gates, reset, and non-Z measurement operations. The trace model does not block adding them: each would be one more `CircuitOperation` case recorded the same way.

## 7. Integration plan [Proposed]

| Milestone | Use |
|---|---|
| M2 | `ComposerSession` (web) gains a lazily computed `trace` for its current program, invalidated by `revision` (like results). A timeline panel holds an `ExecutionCursor`; playback is a `Ticker`/`Timer` in the widget. Native can use the same model without the session. |
| M3 | Amplitude and phase views read `ExecutionSnapshot` (`phase`, `relativePhase`) at the cursor rather than `circuit.currentState`. |
| M5–M6 | No dependency. A trace is derived data and is never persisted. |

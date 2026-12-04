# Qubit Quest v2.7: sessions and connected workspaces

Labels: **[Existing]** means verified in source at `66c13cd` (line references are to that commit). **[Implemented M1]**, **[Proposed]**.

## 1. Session inventory [Existing]

| Host | Session | Mode / policy | Persistence | Check | Undo/redo |
|---|---|---|---|---|---|
| Web Sandbox | `ComposerSession` (`web_app.dart` ~842), circuit from `loadSandboxWithRecovery` | `ComposerPolicy.forMode(sandbox)` | Session `_persist` → `programs.queue(n)` (`SandboxProgramSnapshot.capture`) | — | Session `EditHistory` (100) |
| Web Journey / Mastery | `ComposerSession` (`web_exercise_workspace.dart` ~723) | `journeyExercise` / `masteryChallenge`, `revealTarget` | None (the constructor rejects a save queue) | `_check`: `runSimulation` → `level.evaluateCircuit`; success → `readOnly` | Session |
| Web Notebook experiment | `ComposerSession` on a fresh `QuantumCircuit(example.createExperimentLevel())` (`web_notebook_workspace.dart` ~231) | `notebookExample` | None | — | Session |
| Native Sandbox | `QuantumComposer` (own state), circuit restored from the program | None (level + `ComposerHostCapabilities.nativeComposer`) | Same shared queue object as web; saves from the listener, from `_handleCommittedCircuitEdit`, and on init, dispose and pause | — | **None** |
| Native Journey / Mastery | `QuantumComposer` (`level_ui_router.dart`) | None | None | `_runSimulation(manualCheck)` → `level.evaluateCircuit` | None |
| Native Notebook "Run in Composer" | `QuantumComposer`, temporary, `createEditableComposerLevel()` | None | None | Suppressed | None |
| Bloch Explorer (web) | `BlochLabSession(seed)`; standalone lab or isolated explorations | — | None | — | Lab history |

Experiment isolation holds today:

- each web Notebook experiment and each Bloch exploration has its own session and circuit;
- the Sandbox session is never touched by another destination.

## 2. Duplication and divergence: native `QuantumComposer` vs `ComposerSession`

| Logic | Equivalent? | Notes | M1 action |
|---|---|---|---|
| Model edit calls (`insert…WithOutcome`, `updateGateParametersWithOutcome`, `clearPlacedGatesWithOutcome`, move plans) | **Same model API** | Both delegate validation to `QuantumCircuit` | None needed: already single |
| Insert dispatch by control count | Same model calls, **different guards** | Native has two copies (`_insertGateFromController`, `_handleGateDrop`), auto-selects the control on 2 qubits, and skips `allowsGateType` / `acceptsControlCount` | Retained (behavioural UX differences) |
| Preset-angle editing | **Divergent** | Web locks lesson-preset angles (`policy.allowsAngleEditing`); native lets the learner edit them | Retained; **product decision for M4** |
| Simulation after edit | Equivalent for the model | Native also clears Check feedback | Retained |
| Autosave | Equivalent output | Native triggers twice per edit; the queue de-duplicates identical encodings | Retained (harmless, documented) |
| Undo/redo | Missing on native | Optional future (v2.6 §0) | M4 candidate |
| Gate type → 2×2 operator | Four switch copies (circuit, executor, Bloch model, inspector) | Same factories, different edge handling | **Consolidated in M1** (§4) |

### Evaluation of the deferred native session migration

`ComposerSession` is platform-neutral and could host native. Migrating needs:

1. replacing native's two insert paths with `ComposerPlacementFlow` (native dialogs injected as choosers);
2. a `ComposerPolicy` for native modes that preserves today's native behaviour, including the preset-angle divergence unless M4 changes it;
3. moving lifecycle saves (pause, dispose) to the session host;
4. keeping native Check feedback and `UnexecutedMeasuredCircuit` recovery.

Risk:

- **Medium-high.** `quantum_composer.dart` is about 2,800 lines and is also edited by the uncommitted v2.6 M12D.1/M12F remediation.
- Any change before that work is committed would conflict.

Recommendation:

- Do **not** migrate in M1.
- Schedule it as an optional M4 item ("native undo/redo through `ComposerSession`") after the v2.6 remediation is merged, and only if M4 chooses native undo/redo.

### Legacy and dead paths found (retained, with reasons)

| Path | Status | Reason retained |
|---|---|---|
| `QuantumComposer` delete interaction mode (`_handleCircuitTap` branch, "Tap on a gate to delete") | Unreachable (`_setInteractionMode` is only called with `none`) | Lives in `quantum_composer.dart`; remove after the M12D.1/M12F merge (M4) |
| `QuantumComposer.initialSandboxSnapshot` (schema 1) | Test-only caller | Same file; remove with the above |
| `SandboxPersistenceStore.saveCircuit` / `saveSnapshot` / `loadSnapshot`, legacy `CircuitSaveQueue(write)` | Test-only | Persistence tests exercise the legacy contract; remove only with the M5 persistence work |
| `QuantumComposerController` | Tests only | Test seam; keep |
| Schema-1 decode and `_legacy` load | **Live** (migration source) | Must stay (no data loss) |
| `UnexecutedMeasuredCircuit` | **Live** (native) | Must stay |

## 3. Workspace ownership and transfer boundaries [Proposed, normative from M7]

**Principle: a workspace owns its session. Data crosses a boundary as an immutable value, never as a reference to another workspace's mutable session.**

| Owner | Owns | Never touched by others |
|---|---|---|
| Composer Sandbox | Sandbox sessions per qubit count + autosave slots | No other destination edits them; replacement only by explicit, confirmed user action |
| Composer document session (M5) | One open library document | Library writes go through its own save |
| Journey / Mastery | Exercise session (level-scoped, no persistence) + progress records | Progress is written only by Check success |
| Notebook | Experiment sessions (one per opened example) | Authored examples are read-only sources |
| Bloch Explorer | Lab sessions (standalone + explorations) | — |

### The five transfer kinds

| Kind | Semantics | Source changed? | Target | Existing example |
|---|---|---|---|---|
| **1. Open an isolated experiment** | Create a *new* session from an authored, read-only definition | No | A new disposable session in the destination's own space | Notebook "Open experiment" (web), native "Run in Composer" |
| **2. Copy into a personal circuit** | Snapshot the source program; new document (M5) or confirmed Sandbox replacement | No | Personal storage; fixed operations become deletable | — (M5) |
| **3. Open a saved circuit** | Load a library document into its own session | No (until the user saves) | Document session | — (M5) |
| **4. Transfer a single-qubit state** | Pass an immutable state or seed (amplitudes or authored operations) | No | A new Bloch exploration | Composer → Bloch (`blochSeedForCircuit`, one qubit only); native Notebook → Bloch (final state) |
| **5. Share an immutable representation** | Encode a document value (file, link, QASM) | No | Outside the app, or a new imported copy | — (M6) |

Rules:

1. **No implicit mutation:** no transfer writes into an existing session of another workspace. Opening something always creates a session or asks for explicit replacement.
2. **Copies are deep at the program level.** `CircuitProgram` and `BlochLabSeed` are immutable. `Gate` is immutable in practice (final fields; M1 recommends marking it `@immutable` when that file is next touched).
3. **Provenance, not linkage:** a copy may record `originRef` for display ("from Notebook: Bell pair"). It never re-syncs.
4. **Return navigation restores the source workspace's own state** (already true for Notebook Article/Spread and scroll position since M11G).
5. **Single-qubit only for Bloch:** a multi-qubit register transfers nothing to Bloch until reduced states exist (conventions §8).

### Divergence to resolve (M7)

Web Notebook → Bloch seeds from the *authored operations* (`blochSeedForNotebookExample`, so the steps are replayable), while native seeds from the *final state*. Both are type 4 transfers and both are correct. M7 should choose one presentation or label the difference.

## 4. Consolidation delivered in M1 [Implemented M1]

`QuantumMatrix.targetOperatorFor(type, {angle})` is now the single gate-type → 2×2 operator mapping:

| Caller | Before | After | Behaviour change |
|---|---|---|---|
| `QuantumCircuit._buildSystemMatrixForPlacedGate` (single-qubit cases) | Own `switch` | `targetOperatorFor` after the existing angle check | None |
| `CircuitExecutor._apply` | Own `switch` | `targetOperatorFor` | None for valid programs. A rotation without an angle, which `CircuitProgram` validation already rejects, now raises `CircuitExecutionException` instead of a null-check error. |
| `singleQubitGateMatrix` (Bloch Explorer) | Own `switch` | `targetOperatorFor` with the Explorer's π/2 default | None for finite angles. A non-finite angle now throws instead of producing a NaN matrix; the Explorer's angle parser already rejects such input. |
| `gate_inspector_panel.dart` `_rotationMatrix` | Rotation-only helper | Unchanged | Only ever called for rotations; left as it is |

Controlled multi-qubit system matrices are unchanged: they already go through the single `QuantumMatrix.controlled` kernel (M7).

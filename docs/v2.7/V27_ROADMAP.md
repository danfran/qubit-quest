# Qubit Quest v2.7: Connected Quantum Laboratory (roadmap)

Status: **M1 implemented (2026-12-04), awaiting review.** This file is the tracked record of v2.7 decisions and commitments; `/reports` is git-ignored.

The v2.6 platform strategy (`docs/v2.6/V26_ROADMAP.md` §0) still applies:

- web is the primary platform for laboratory capabilities;
- native is a curated experience;
- feature parity is not a requirement;
- iOS receives no v2.7 effort unless a decision changes that.

Every milestone below states its platform scope.

## 0. Baseline and preconditions

| Item | State at M1 |
|---|---|
| `main` | `66c13cd` "bump version 2.7." (`pubspec` 2.7.0+38). M1 does not change the version or build number. |
| v2.6 M12D.1 + M12F remediation | **Implemented and verified, but uncommitted.** It lives only in worktree `worktree-m12d1-compact-landscape` (base `aeaf2b8`, 2.6.0+37), not in `main`. |
| Consequence | v2.7 M1 is built on `main` and is **additive**: new files plus small model edits. It does not touch `quantum_composer.dart` or the widgets that M12D.1/M12F change. **Precondition for M4 and for the v2.7 release:** the M12D.1/M12F work is committed and merged, and v2.6 is released or formally superseded. |

## 1. Milestones

### M1: Architecture foundations and consolidation. **Implemented, in review**

- **Objectives:**
  - audit the simulator, circuit representation, sessions, persistence and transfers;
  - an execution-trace foundation;
  - low-risk consolidation;
  - a circuit-document design;
  - workspace ownership rules;
  - a scientific conventions reference;
  - this roadmap.
- **Dependencies:** none.
- **Architecture:**
  - `CircuitExecutor.trace` and `circuit_execution_trace.dart` give initial, per-operation and per-column snapshots, sampled or chosen measurement trajectories, and an immutable cursor;
  - `QuantumMatrix.targetOperatorFor` is now the single gate → operator mapping;
  - see `V27_EXECUTION_ARCHITECTURE.md`, `V27_CIRCUIT_DOCUMENT.md`, `V27_CONNECTED_WORKSPACES.md` and `V27_SCIENTIFIC_CONVENTIONS.md`.
- **Acceptance:**
  - focused tests for X, X·X, H·H, Bell, GHZ, relative/global phase, rotations, same-column operations, CCX/MCX, reusable phase oracles, simulator agreement and measurement trajectories;
  - existing simulator, persistence, Bloch and content suites pass;
  - no user-visible change;
  - no version change.
- **Platforms:** shared model only.

### M2: Execution timeline and intermediate-state inspection

- **Objectives:**
  - a timeline over the current circuit: initial state, step by operation or by column, forward and back, play/pause/speed, scrub;
  - the circuit highlights the current position;
  - the state and probabilities panels show the snapshot at the cursor;
  - measured circuits: show the deterministic prefix, then one recorded run labelled "this run", and choose an outcome branch where `exactDistribution` has more than one.
- **Dependencies:** M1 trace.
- **Architecture:**
  - the session exposes `trace` (lazy, invalidated by `revision`);
  - the UI holds an `ExecutionCursor`, and playback timing stays in the widget (reduced-motion aware, reusing the Bloch Explorer's M11F playback pattern);
  - no persistence;
  - shots never pair with a state.
- **Acceptance:**
  - every snapshot matches the trace tests;
  - stepping back through a measurement shows the recorded pre-measurement state;
  - keyboard access (step, play/pause) and semantics;
  - no regression in Check, results or undo/redo.
- **Platforms:** web (laboratory Composer and Notebook experiments). Native: optional, read-only stepping in the Sandbox if it fits the curated scope; a product decision.

### M3: Amplitude and phase visualisation

- **Objectives:**
  - per-basis amplitude magnitude and phase (colour wheel, or the phase-disc convention of `V27_SCIENTIFIC_CONVENTIONS.md` §5) at the cursor;
  - relative phase made visible;
  - global phase labelled as unobservable;
  - **target panel amplitudes** (v2.6 backlog);
  - optional pinned Results tabs (v2.6 backlog, deferred from M5/M9).
- **Dependencies:** M2 (cursor), M1 (`phase`, `relativePhase`).
- **Architecture:**
  - reads `ExecutionSnapshot`;
  - reuses `StateVectorDisplay`, the `qq_scientific_primitives.dart` components (`QqCurrentStatePanel`, `QqDataTable`) and `ComplexAmplitudePlane`;
  - no new formatter (notation guide).
- **Acceptance:**
  - phases correct for S, T, Rz and CY fixtures;
  - zero amplitudes show "undefined phase";
  - legible at the 640/908 tiers;
  - colour is not the only carrier (accessibility).
- **Decision needed:** reduced single-qubit states (Bloch vector inside the sphere for entangled registers) are scientifically adjacent but **not committed**. Either schedule them here as a bounded feature (partial trace plus a labelled "mixed" Bloch vector) or keep them deferred.
- **Platforms:** web; native reuses the amplitude table where it already exists.

### M4: Extended gates and editing

- **Objectives:**
  - new gates from the v2.6 §3.4 proposals: **SWAP, S†, T†**, and possibly P(θ). The set is confirmed at M4 start;
  - editing improvements: multi-select move and delete, copy/paste of operations;
  - resolution of the **native preset-angle divergence** (web locks lesson-preset angles; native allows editing them);
  - optionally native undo/redo through `ComposerSession` (the deferred native session migration);
  - removal of native dead paths (delete mode, schema-1 initial snapshot);
  - M12C-N09 (circuit-scroll discoverability) and N11 (cosmetic) if still relevant.
- **Dependencies:**
  - M1 (one operator mapping; a new gate is added in one place plus the schema);
  - **the M12D.1/M12F merge** (native file).
- **Architecture:**
  - additive schema-2 `gateType` values (older builds reject unknown types, as today);
  - SWAP as a two-target operation needs a footprint and painter case and an executor kernel (a permutation, no 2×2), so it is the one gate that extends `UnitaryOperation`;
  - the conventions guide gains the gate rows.
- **Acceptance:**
  - matrix, executor and trace agree for every new gate;
  - persistence round-trips;
  - older saved circuits are unaffected;
  - Notebook gate articles exist for any new gate.
- **Platforms:** gates on both platforms where the palette allows them; editing features web-first.

### M5: Named circuit library

- **Objectives:**
  - save, rename, describe, duplicate, delete and open named circuits (`CircuitDocument`);
  - "Save to library" from the Sandbox, Notebook experiments and completed exercises (as copies);
  - a library browser;
  - **Sandbox entry chooser** (v2.6 backlog) folded into the library entry point.
- **Dependencies:** M1 design (`V27_CIRCUIT_DOCUMENT.md`), M4 (gate set stable).
- **Architecture:**
  - new `qq_circuit_*` keys;
  - Sandbox slots unchanged;
  - verified writes;
  - a rebuildable index;
  - a document session separate from the Sandbox session.
- **Acceptance:**
  - no existing Sandbox circuit is lost, moved or overwritten (tested upgrade path from 2.6.0+37 and 2.7.0+38 storage);
  - corrupt documents are isolated;
  - every copy is a copy;
  - downgrade safety.
- **Platforms:** web; native storage-compatible, with the native UI scope decided at M5 start.

### M6: Import, export and sharing

- **Objectives:**
  - export and import Qubit Quest JSON (`CircuitDocument` envelope);
  - optional OpenQASM export (and import, if a parser is justified);
  - copy as text or LaTeX;
  - share links that open as a copy.
- **Dependencies:** M5.
- **Architecture:**
  - immutable value transfers only;
  - strict validation;
  - import always creates a new document;
  - a dependency decision for any QASM parser.
- **Acceptance:**
  - round trip export → import is identical, except for `documentId` and timestamps;
  - malformed files are rejected with a clear reason;
  - the q0 = LSB convention is stated in exports;
  - link size bounds.
- **Platforms:** web; native share sheet optional.

### M7: Connected workspaces and web integration

- **Objectives:**
  - implement the five transfer kinds (`V27_CONNECTED_WORKSPACES.md` §3) consistently:
    - Notebook ↔ Composer;
    - Journey/Mastery solutions → personal copy (after completion);
    - Composer ↔ Bloch;
  - **Mastery ↔ Notebook concept links** (v2.6 content gap);
  - resolve the Notebook→Bloch seeding divergence (operations on web, final state on native);
  - **Router migration** for browser Back/Forward and lesson- and document-level URLs (v2.6 D8 remainder);
  - Notebook video UI only if content exists.
- **Dependencies:** M5 (documents), M6 (links).
- **Architecture:**
  - no transfer mutates another workspace's session;
  - routes encode ids, never state;
  - the hash-route compatibility of v2.6 links is kept.
- **Acceptance:**
  - every transfer creates or explicitly replaces;
  - existing `#/…` links still resolve;
  - Back/Forward behave across destinations.
- **Platforms:** web; native keeps its navigator and offers the transfers that fit.

### M8: Final verification and release

- **Objectives:**
  - full regression;
  - release web build;
  - Android 16 and 14 release builds;
  - persistence upgrade tests;
  - **a manual TalkBack walkthrough by a person** (outstanding since v2.6 M12E);
  - documentation and the release record;
  - version and build finalised by the owner.
- **Dependencies:** all previous milestones, and the v2.6 remediation merged.
- **Acceptance:**
  - zero regressions;
  - review material per `docs/VISUAL_MILESTONE_REPORTING.md`;
  - owner approval.
- **Platforms:** web and Android; iOS excluded unless decided otherwise.

## 2. Reconciliation with v2.6 deferred items

| v2.6 item (source) | v2.7 assignment |
|---|---|
| Named circuit library (D2) | **M5** |
| Native measurement execution UI | Not scheduled (optional future; v2.6 §0). Documents may hold measured circuits; native keeps the recovery path |
| Native `ComposerSession` migration / native undo/redo (§9) | **M4, optional**, after the M12D.1/M12F merge; evaluated in M1 (`V27_CONNECTED_WORKSPACES.md` §2) |
| Reduced density matrices / mixed states | **M3 decision** (not committed) |
| Pinned Results tabs | **M3** (optional) |
| Target panel amplitudes | **M3** |
| Back/Forward history, lesson URLs (D8 remainder) | **M7** |
| Notebook video references UI | **M7**, only if content exists; otherwise stays deferred |
| Mastery ↔ Notebook concept links | **M7** (needs authored content) |
| Sandbox entry chooser | **M5** |
| SWAP, S†, T† (§3.4) | **M4** |
| M12C-N09 scroll discoverability, N11 cosmetics | **M4** (native, after merge) |
| M12E-O02 (small phone at 1.3×) | Accepted as inherent in v2.6; not scheduled |
| M12E-O03 (L71 Discovery section below the fold) | **M8** polish candidate |
| Manual TalkBack walkthrough | **M8** (person required) |
| D15 completed-lesson review mode, D16 hint history | Not v2.7 (curriculum/UX scope); kept as future considerations |
| Learning Map concept links, chapters 13–14 | Not v2.7 (content) |
| Native Bloch measurement, native replay migration | Not scheduled |
| iOS project migration | Out of scope (no iOS effort) |
| Consistent palette ordering (tracked for M8 in v2.6) | **Already done** in v2.6 M11D ("one palette order"); closed |

## 3. Discrepancies found in M1 (not silently resolved)

1. **v2.6 work not on `main`.** M12D.1 and M12F exist only uncommitted in a worktree, so `main` (v2.7 base) lacks them.
   - *Action:* the owner commits and merges them. M4 and the release depend on this.
2. **`V26_ROADMAP.md` is partly stale on `main`:**
   - the header still says "Remaining: M11 release";
   - §6 lists the §3.3 chapter and challenges as "Deferred … to be scheduled", but M10 delivered them (Chapter 14, Mastery 43–48);
   - §8 says "Bump in M8".

   The worktree copy of that roadmap was updated during M12F but is also uncommitted. Not edited in M1, to avoid a conflict; reconcile after the merge.
3. **Version.** The brief says "do not change the version yet", but `main` is already 2.7.0+38 (owner commit `66c13cd`). M1 leaves it unchanged.
4. **Preset-angle editing differs between native and web.** It is undocumented in v2.6, found in the M1 audit, and assigned to M4.
5. **Notebook → Bloch seeding differs between web and native** (operations vs final state). Both are scientifically correct; assigned to M7.
6. **Validation phase semantics.** `evaluateCircuit` is exact by default (global phase matters) unless a level opts into `physicalState`. This is correct but was not written down; it is now documented in `V27_SCIENTIFIC_CONVENTIONS.md` §5.

## 4. Risks

| Risk | Impact | Mitigation |
|---|---|---|
| The v2.6 remediation is never merged, or conflicts with v2.7 | High | M1 is additive; merge before M4; native work waits |
| Trace memory on large circuits | Low | The executor budget caps it; about 3k amplitude pairs at 5 qubits × 100 operations |
| Timeline UI implying a measured trajectory is the distribution | Medium (scientific) | `V27_EXECUTION_ARCHITECTURE.md` §5 rules; M2 acceptance |
| Library migration losing Sandbox work | High | No migration: copy-only, Sandbox keys untouched, upgrade tests in M5 and M8 |
| New dependency for QASM import | Low | Decide in M6; export needs none |

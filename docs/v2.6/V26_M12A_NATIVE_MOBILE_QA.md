# Qubit Quest v2.6 — M12A: Independent native mobile QA and release readiness

| | |
|---|---|
| Date | 2026-11-30 |
| Source revision | `6c2abc5` (`main`, "m11g done.", clean working tree) |
| Application version | `2.6.0+37` (`pubspec.yaml`; installed `versionName=2.6.0`, `versionCode=37`). Not modified. |
| Previous release used for the upgrade test | `2.5.1+36`, built from `ccd4ed1` ("candidate 2.5.1.") in a scratch worktree |
| Toolchain | Flutter 3.41.9 (stable), Dart 3.11.5, Xcode 27.2, macOS 27.2.1 (arm64) |
| Evidence | `reports/screenshots/v26_m12a/` (git-ignored): 88 original screenshots, 7 defect crops, 25 contact sheets, logs, QA harness |
| Role | Independent QA. No production code, content, version or test was changed (§16). |

**Final recommendation: NO-GO** for the native build as it stands. The expected outcome after a short M12B is **GO WITH KNOWN LIMITATIONS** for Android. iOS/iPadOS is **INSUFFICIENT VERIFICATION** (§4, §11, §14).

---

## 1. Executive summary

I tested the native Android app as a release build on emulators: phone, emulated small phone, Pixel-Tablet-geometry tablet, all four orientations, and large system text. I also ran the full automated suite and static analysis, added three temporary QA harnesses, and upgraded in place from the real 2.5.1 release.

The native app is broadly stable:
- No crash, blank screen, rendering exception or data loss was observed in any session.
- Persistence is robust. Progress, Mastery completion and Sandbox circuits survived:
  - a force stop;
  - process death while backgrounded;
  - offline use;
  - orientation changes;
  - an in-place upgrade from 2.5.1.
- Shared simulation results shown on device were correct in every case I checked against hand calculation. That includes:
  - CY phases;
  - MCX activation;
  - the dense 5-qubit T/Z phases;
  - global phase in the Bloch Explorer;
  - the full operator matrix.
- Explicit Check is required everywhere. Operator-equivalence activities reject the "matches the displayed input" trap (Lesson 68 verified on device).

Three **P1** defects block the release:

1. **M12A-D01:** Mastery 45 displays the wrong logical condition. The `\overline{q_4}` bar is not drawn by the native TeX renderer, so learners read *q₃ ⊕ (q₀·q₂·q₄)* where the task requires q₄ = 0.
2. **M12A-D02:** Native palette drops resolve at the dragged tile's **top-left corner**, not at the finger.
   - On tablets, a gate dropped onto a wire lands on the wire above. This reproduced 4/4 times; CX and X both landed on the wrong qubit.
   - The bottom wire only accepts a drop when the finger is inside a strip of about 16 dp at the canvas edge.
   - The web palette already uses a pointer anchor.
3. **M12A-D03:** The Bloch sphere is drawn as a **mirror image** (projection determinant −1). Rotation directions therefore look reversed, even though every number is correct.
   - This is shared with the web and pre-existing since at least 2.5.1.

Notable **P2** findings:
- raw TeX in three concept intros (D04);
- Lesson 3 accepts a single gate despite its stated constraint (D05);
- a native Sandbox measurement that can be placed but never run (D06);
- the tracked tablet layout problem, which still reproduces and also affects tablet portrait (D07);
- screen-reader semantics gaps (D08).

iOS could not be built in this environment, so nothing is claimed for iOS or iPadOS.

## 2. Native feature inventory

Entry point: `main.dart` → `MyApp` → `HomePage` (`lib/screens/home_page.dart`). The web shell (`web_app.dart`) is not used on native.

| Destination (home card) | Native implementation | Shared components | Status on device |
|---|---|---|---|
| Continue Journey / Learning Journey | Catalogue page in `home_page.dart`; lessons routed through `level_ui_router.dart` (`McqScreen`, `FillTheGateScreen`, `CircuitReadingScreen`, `MeasurementLabScreen`, `QuantumComposer`) | `QuantumCircuit`, `ComposerLevel.validateCircuit`, `CampaignProgressController`, `ComposerCircuitCanvas`, `ComposerGatePalette` | Exposed, all 14 chapters / 71 lessons |
| Mastery Challenges | Catalogue in `home_page.dart`, the same screens | `mastery2Catalogue`, `MasteryEvidenceView`, `LatexText` | Exposed, 48 challenges, always open (D10) |
| Quantum Notebook | `DiscoveriesScreen`, `NotebookEntryScreen` (`learning_flow_widgets.dart`) | `notebookEntries`, `NotebookSearchIndex`, `ExecutableNotebookExampleView` | Exposed: index, search, entries, executable examples, Open in Composer (temporary session), Open in Bloch (1 qubit) |
| Learning Map | `LearningMapScreen` | — | Exposed (chapters 1–14) |
| Bloch Explorer | `BlochExplorerScreen` | `BlochExplorerModel`, `BlochSpherePanel`, `BlochProjection` | Exposed: gates, rotations with angle, undo/redo/replay/reset, history, state maths. **No measurement.** |
| Sandbox Composer | `QuantumComposer` with `ComposerSessionOwnership.sandbox`, 1–5 qubits | `QuantumCircuit`, `SandboxWorkspacePersistence` (schema 2 plus legacy read) | Exposed: all 15 gates including CY and MCX (M10), tap-to-place measurement, Operator Matrix, Clear, drag-off removal. **No undo/redo, no measurement execution.** |
| Menu | Solution Videos (YouTube), Rate Us, Privacy Policy (WebView), About | — | Not exercised beyond opening the composer menu |

v2.6 changes that affect native indirectly (from `git diff ccd4ed1..HEAD`):
- Chapter 14 (lessons 67–71);
- Mastery 43–48;
- `guidedDiscoveryLevelCount` changed from 66 to 71;
- CY/MCX in the native palette and Sandbox schema (`controlQubits`);
- Sandbox schema-2 persistence with legacy fallback;
- new Notebook discoveries and examples.

`quantum_composer.dart` itself changed by about 100 lines (MCX placement and Sandbox load recovery).

Persistence is handled by `SharedPreferencesAppStorage`:
- progress uses schema-3 A/B records with an active pointer, and keeps legacy and v2 keys as the recovery source;
- the Sandbox keeps schema-2 active/previous references per qubit count, plus a legacy per-qubit snapshot read path;
- discoveries are derived from progress.

## 3. Platform differences (not defects)

| Area | Web (M11) | Native | Assessment |
|---|---|---|---|
| Composer | Laboratory workspace, inspector, undo/redo, circuit scale | Single-screen Composer with palette, canvas and state panels; Clear only | Intentional (native session adoption deferred to v2.7, roadmap §6). Coherent for small circuits; see §12 for undo. |
| Measurement | Run once and shots, exact vs observed comparison | Placement only (D06); no execution | Documented deferral. The **exposure** of placement is the problem (D06). |
| Bloch Explorer | Measurement basis, shots, exact vs observed, experiment panels | Sphere, gates, rotations, history, maths dialog | Appropriate simplification for mobile. |
| Notebook | Article/Spread, experiment header with breadcrumb and "Isolated experiment" | List and entry pages; examples open a plain "Composer" | Appropriate. Isolation itself is verified (§6.5). Adding a small "isolated example" label would help (§12). |
| Gate inspector, educational inspector | Contextual inspector panel | Not exposed | Acceptable omission. |
| Journey review | Completed-state review | Reopens the lesson fresh (D15) | Minor inconsistency with native Mastery, which shows ✓ and the circuit. |
| Navigation | Hash routes, shell | Stack navigation, system Back | Native-appropriate. |

## 4. Testing environments

| Configuration | Device | Build | Used for |
|---|---|---|---|
| Standard phone, portrait and landscape | AVD `inc_audit_api36_phone`, Android 16 (API 36), 1080×2400 @420 dpi (411×914 dp) | Release `2.6.0+37`; `2.5.1+36` for the upgrade | Journey, Mastery, Composer, Bloch, lifecycle, offline, upgrade |
| Small phone, portrait | Same AVD, `wm size 720x1280` and `wm density 320` (360×640 dp); font scale 1.3 for the large-text pass | Release | Layout, scrolling, large text |
| Tablet, landscape and portrait (Pixel Tablet geometry) | AVD `inc_audit_api36_tablet`, Android 16, 2560×1600 @320 dpi (1280×800 dp) | Release | Chapter 14, Mastery 45, Notebook, 5-qubit Composer, rotation |
| Pixel Tablet, Android 14 | AVD `Pixel_Tablet` (API 34, Play image) | **Not used** | It holds a 2.5.1 release install with existing data that could not be backed up (not debuggable). I left it untouched, as the brief requires. Same screen geometry is covered by the API 36 tablet; **Android 14-specific behaviour is not verified.** |
| iPhone / iPad | iPhone 16 and iPad (10th gen) simulators were booted | **Build failed** (§11) | Not verified |
| Real hardware | — | — | Not available |

Isolated test data:
- Both audit AVDs started without the app installed.
- To reach Chapter 14 without playing 66 lessons, I briefly rooted the tablet AVD and wrote a canonical schema-3 progress record (lessons 1–66 complete, frontier 67) into the app's own preferences. I generated the record with the app's own `SharedPreferencesCampaignProgressStore` over `InMemoryAppStorage` (`qa_harness/qa_m12a_seed_test.dart`).
- At the end, both AVDs were restored: the app was uninstalled and rotation, font scale, display size and root were reset.
- Interaction was driven with `adb` input (`draganddrop`, `motionevent`, `tap`, swipes). UI was located through UI Automator dumps of the Flutter semantics tree (`qa_harness/qa.sh`, `dump.py`).

## 5. Test coverage matrix

Legend: **E** = executed on device, **A** = automated test executed, **S** = source assessment only, **—** = not verified.

| Area | Phone P | Phone L | Small P | Tablet L | Tablet P | iOS | Notes |
|---|---|---|---|---|---|---|---|
| Clean install, first launch | E | — | — | E | — | — | |
| Returning launch, force stop | E | — | — | E | — | — | |
| Upgrade 2.5.1 → 2.6.0 (progress, Mastery, Sandbox) | E | — | — | — | — | — | |
| Background, process death, resume | E | — | — | — | — | — | |
| Offline operation | E | — | — | — | — | — | Airplane mode, cold start, editing, saving |
| Orientation change while editing | — | E | — | E | E | — | Lesson 3, Bloch, 5-qubit Sandbox, M45 review |
| System Back | E | — | — | E | — | — | D17 |
| Safe areas, status/navigation bars | E | E | E | E | E | — | No overlap seen |
| Journey: onboarding, lesson 1, locks, progression | E | E | E | E | — | — | Lessons 1–5, 67, 68 played; persistence verified |
| Journey: Chapter 14 (CY, MCX, operator check) | — | — | — | E | — | — | L67, L68 completed; L68 single-input trap rejected |
| Hints, fixed gates, explicit Check | E | E | — | E | — | — | |
| Mastery: MCQ, circuit, 5-qubit MCX, review, completion | E | — | E | E | E | — | Challenges 1, 2, 45 |
| Composer: 1–5 qubits, single, CY, MCX, measurement, Operator Matrix, Clear, removal | E | — | — | E | E | — | |
| Composer: undo/redo, gate inspector | S | | | | | | Not exposed on native |
| Notebook: index, search, entry, examples, Open in Composer, isolation | — | — | — | — | E | — | |
| Bloch: gates, S/H direction, global phase, maths, landscape | E | E | — | — | — | — | |
| Bloch / measurement: basis, shots | S | | | | | | Not exposed (§3) |
| Scientific regression (shared simulator) | A + E | | | | | | §7 |
| Large text (1.3×) | — | — | E | — | — | — | |
| Screen-reader semantics | E (UI Automator tree) | | | E | | | TalkBack not run |
| Performance, memory | E (startup, log volume) | | | E (memory, inconclusive) | | | §10 |

## 6. Executed test results

### 6.1 Static analysis and automated suite

| Run | Result | Log |
|---|---|---|
| `flutter analyze` | 37 issues, **all `info`** (lints, mostly `curly_braces_in_flow_control_structures`; 1 deprecated `withOpacity` in `webview_page.dart`); 0 warnings, 0 errors | `logs/flutter_analyze.txt` |
| `flutter test` (139 files) | **2069 passed, 1 skipped, 0 failed** in 2 min 42 s | `logs/flutter_test_full.txt` |
| Skipped | `journey_shell_inspector_resize_test` "Journey shell resize preserves Inspector mode…": `skip: true` since M11D (web test seam). Pre-existing and not native. | |
| New failures | None | |
| `flutter build apk --release` | Built (`app-release.apk`, 59.6 MB) | `logs/build_apk_release.txt` |

Coverage limitation: the suite contains no `integration_test` or `flutter_driver` tests, and no test exercises the native palette with a finger-position drop. That gap is why D02 escaped: the web scale tests assert "palette drops land on the slot under the pointer", but only for the web palette panel.

### 6.2 Temporary QA harnesses (moved to `qa_harness/`, not left in `test/`)

| Harness | Result | Purpose |
|---|---|---|
| `qa_m12a_scientific_test.dart` | 15/15 pass | §7 identities on the shared simulator, plus inventories of validation modes and of TeX in plain-text native dialogs |
| `qa_m12a_bloch_handedness_test.dart` | **0/3 pass** (determinant −1 for the native default, the zero and the web cameras) | Evidence for D03 |
| `qa_m12a_seed_test.dart` | Pass | Canonical progress records for seeding |

### 6.3 Lifecycle and persistence

| Test | Result |
|---|---|
| Clean install, first launch (tablet) | Home renders; "Next: Lesson 1"; Mastery "0 / 48". First cold start 2845 ms. |
| Lesson 1 completed, then force stop and relaunch | "Next: Lesson 2" kept. Cold start 661 ms. |
| Upgrade: on 2.5.1, completed lessons 1–2, Mastery 1, and a 2-qubit Sandbox H(q0), X(q1); then `adb install -r` 2.6.0+37 | Pass. "Next: Lesson 3", "1 / 48 completed" (was "1 / 42"), Sandbox restored with (1/√2)\|10⟩ + (1/√2)\|11⟩ |
| Sandbox measurement circuit, then force stop | Measurement restored; no crash |
| Offline (airplane mode, Wi-Fi and data off): build a 3-qubit circuit, background, `am kill`, relaunch | Pass. Circuit restored. Cold start 3646 ms. The app returns to Home rather than to the Sandbox (no state restoration, which is acceptable). |
| Rotation during the 5-qubit edit (tablet), Bloch (phone), M45 review (tablet), Lesson 3 (phone) | State and circuits preserved; no exceptions in logcat |
| Rapid double tap on a home card | One route pushed (one trial) |
| System Back to the launcher | Standard |
| Notebook example opened in Composer, edited, returned | Notebook entry kept its result; Sandbox 2 still empty (isolation holds) |

### 6.4 Journey and Mastery (selected)

| Test | Result |
|---|---|
| Check on an empty circuit (L1, L67) | "Not yet: Adjust the gates and try again." No progress recorded. |
| Live state updates; no completion until Check | Pass (L1, L67, L68, M45) |
| L67 solved (CX(q0→q1), S, H) → \|01⟩ | Discovery Complete; Notebook updated |
| L68: single X on q1 (matches the displayed target) | **Rejected**, correctly (unitary validation) |
| L68: MCX(q0,q2,q3 → q1) through the shared dialog | Complete |
| M45: X(q4), MCX(q0,q2,q4 → q3), X(q4) | "Challenge Complete" with key insight; review shows ✓ Completed |
| L3: single X | **Accepted** (D05) |
| Hints (L5) | 1/2 → 2/2, then disabled (D16) |
| Fixed gate drag-off (L2) | Rejected; state unchanged |
| MCX on 2 qubits | Clear rejection: "MCX needs at least 4 qubits…" |

## 7. Scientific verification results

| Check | Method | Result |
|---|---|---|
| H\|0⟩ = \|+⟩; H² = I | A | Pass |
| Y\|0⟩ = i\|1⟩; Z\|1⟩ = −\|1⟩ | A | Pass |
| Bell, 5-qubit GHZ | A | Pass |
| Relative-phase interference (HZH\|0⟩ = \|1⟩); XZX\|0⟩ = −\|0⟩ | A | Pass |
| CX with different control/target positions, ordering \|q(n−1)…q0⟩ | A; E (L67, Sandbox) | Pass |
| CY phases (\|c=1,t=0⟩ → i, \|c=1,t=1⟩ → −i) | A; E: Sandbox H(q0), X(q1), CY(q1→q0) → −(i/√2)\|10⟩ + (i/√2)\|11⟩ | Pass |
| MCX activation and non-activation (4 controls) | A; E (L68, M45) | Pass |
| Oracle compute/uncompute (CCX·Z·CCX) | A | Pass |
| Rx(2π) = −I, Rx(4π) = I | A | Pass |
| Normalisation, dense 5-qubit | A; E: H⊗5, T(q0), Z(q2) → (1/√32), (1/8 + i/8), −(1/√32)… | Pass. Hand-checked: e^{iπ/4}/√32 = (1+i)/8 |
| Operator Matrix CY(q1→q0)·(X⊗H) | E, hand-checked columns 0–2 | Pass |
| Notebook "The phase is physical" example | E: Run → (1/2 + i/2)\|00⟩ + (1/2 − i/2)\|01⟩; authored text ((1+i)\|00⟩ + (1−i)\|01⟩)/2 | Pass (authored claim matches the simulation) |
| Bloch H then S → (0, 1, 0) | E | Numbers pass; **drawing mirrored (D03)** |
| Bloch Y·X\|0⟩ = −i\|0⟩ | E: θ = 0, γ = 4.71 rad (3π/2 ≡ −π/2) | Pass (global phase preserved and shown) |
| Validation-mode inventory | A: 22 unitary, 39 final-state, 7 physical-state Composer activities | Every activity whose task says "reusable", "every input" or "complete operator" uses `unitary`, so single-input matching cannot pass them. J46 (final state) reviewed: its wording does not require operator equivalence. |
| Displayed mathematics | E | **D01** (wrong condition), **D04** (raw TeX), D12 (minor notation) |

Distinctions are preserved where they are shown: statevector equality (`finalState`), physical equivalence up to global phase (`physicalState`, J70), and operator equivalence (`unitary`, all 32 inputs for L68 and M45).

## 8. Confirmed defect register

Severity follows §15. "Freq." is reproductions / attempts.

### M12A-D01 — P1 — Mastery 45 shows the wrong logical condition
- **Feature / device:** Mastery 45 "Every Control Matters"; tablet landscape and portrait (renderer shared by all native sizes).
- **Preconditions:** none (Mastery is always open).
- **Steps:**
  1. Mastery → Challenge 45 → Start Challenge.
  2. Read CONDITION.
- **Expected:** *q₃ ↦ q₃ ⊕ (q₀·q₂·q̄₄)*. The source is `\overline{q_4}` (`mastery_2_presentation.dart:802`).
- **Actual:** *q₃ ↦ q₃ ⊕ (q₀·q₂·q₄)*, with no bar. This contradicts the task ("q4 = 0") and the solution.
- **Freq.:** 2/2 (landscape, portrait).
- **Evidence:** `defects/D01_m45_condition_overline_missing.png`.
- **Suspected source:** native `LatexText` → flutter_tex MathJax SVG → `flutter_svg` does not draw MathJax's overline element. Fraction bars and radicals render correctly (`tab_p_05`). `\overline` occurs only here. Web rendering was not checked (out of scope).
- **Disposition:** fix before release. Either make the renderer draw overlines, or author the condition as `(1 \oplus q_4)` or `\lnot q_4` and add a renderer regression check.

### M12A-D02 — P1 (tablet) / P2 (phone) — Palette drops resolve at the dragged tile's corner, not the finger
- **Feature / device:** every native Composer host (Journey, Mastery, Sandbox, Notebook examples). Reproduced on the tablet in landscape and portrait.
- **Preconditions:** a circuit with two or more qubits.
- **Steps:**
  1. Lesson 67 (or any multi-qubit circuit).
  2. Press the centre of the CX tile.
  3. Drag until the finger and the tile are centred on the q1 wire.
  4. Release.
- **Expected:** target q1, the wire under the finger. The web palette panel uses a pointer anchor (`composer_gate_palette_panel.dart:478`).
- **Actual:** the drop preview highlights q0, and the gate lands on **q0**, one wire up.
  - Seen four times: CX in L67 twice, X in M45, and H on q4 in the 5-qubit Sandbox.
  - The last wire only accepts a drop when the finger is in a strip of about 16 dp at the canvas's bottom edge.
  - The same offset applies horizontally, by column.
- **Freq.:** 4/4 on the tablet. On the phone, the dense 38 dp tiles give about 19 dp of offset, below the 20 dp half-pitch, so drops near a wire's centre usually land correctly. That makes the problem intermittent there, not absent.
- **Evidence:** `defects/D02_palette_drop_offset_preview.png` (finger marked), `tab_l_23`, `tab_l_24`.
- **Suspected source:**
  - `ComposerGatePalette._draggableGate` and `_draggableMeasurement` (`lib/widgets/composer_gate_palette.dart` around lines 273 and 328) use `Draggable` with the default `childDragAnchorStrategy`.
  - `ComposerCircuitCanvas` maps `details.offset` (the feedback's top-left corner) to a slot (`composer_circuit_canvas.dart:522`, `:938`).
  - The canvas's own placed-gate draggables use `pointerDragAnchorStrategy`.
- **Disposition:** fix before release. Use a pointer anchor (or centre the feedback on the pointer), and add a native test that asserts "lands under the pointer".

### M12A-D03 — P1, pre-existing, shared with web — The Bloch sphere is drawn as a mirror image
- **Feature / device:** Bloch Explorer (native), and every `BlochSpherePanel` user (web Bloch laboratory, Notebook Bloch).
- **Steps:**
  1. Bloch Explorer → Instant.
  2. Tap H, then S.
- **Expected:** a right-handed drawing. With +X drawn right and slightly behind, and +Z up, the +Y axis must be drawn **behind**. Seen from +Z, X→Y turns counter-clockwise.
- **Actual:**
  - +Y is drawn in front (`ph_p_31`).
  - `BlochProjection.project` maps (x, y, z) to (screen right, toward viewer, screen up), which is a reflection.
  - The QA harness measures det = −1 for the native default camera (yaw −0.55, pitch 0.32), for yaw = pitch = 0, and for the web camera.
  - Every rotation is therefore shown turning the wrong way, even though θ, φ, x/y/z and the probabilities are all correct.
- **Freq.:** deterministic.
- **Evidence:** `defects/D03_bloch_mirror_projection.png`, `logs/qa_m12a_bloch_handedness_test.txt`.
- **Suspected source:** `lib/widgets/bloch_sphere_panel.dart` `BlochProjection._rotate`, `project`, `stateForPoint` and `_inverseRotate` (unchanged since `8b610a9`, 2026-08-22). A correct fix negates the depth axis (or the screen x-axis) consistently in projection, depth sorting and drag inversion.
- **Disposition:** fix in M12B (shared). If it is deferred, it must at least be recorded as a known scientific limitation for both platforms. I recommend fixing it, because v2.6 positions the Bloch Explorer as a laboratory.

### M12A-D04 — P2 — Raw TeX source shown in native concept intros
- **Feature / device:** the "Before You Start" dialog in native `QuantumComposer`; all sizes.
- **Steps:** Journey → Lesson 67 → Experiment.
- **Expected:** rendered (|00⟩+|11⟩)/√2.
- **Actual:** `\((|00\rangle+|11\rangle)/\sqrt{2}\)` printed literally.
- **Affected (inventory, `qa_m12a_scientific_test`):** J63, J67 and M44 concept intros. No hint contains TeX.
- **Freq.:** 1/1 on device (L67); J63 and M44 from the inventory.
- **Evidence:** `defects/D04_l67_concept_intro_raw_tex.png`.
- **Source:** `quantum_composer.dart` `_showConceptIntro` and `_showNextHint` use plain `Text`.
- **Disposition:** fix in M12B. Render with `LatexText`/`NativeMathText`, or rewrite those three strings in Unicode.

### M12A-D05 — P2 — Lesson 3 accepts a single gate although the goal requires more than one; the success text then misdescribes the circuit
- **Feature / device:** Journey Lesson 3 "Different Paths"; phone landscape. The logic is shared, so it is expected on web too (not verified there).
- **Steps:**
  1. Lesson 3 → place one X → Check.
- **Expected:** rejection or guidance. The goal says "Reach |1⟩ from |0⟩ after adding more than one gate".
- **Actual:** "Discovery Complete — Equivalent Results: *Three X gates still ended at |1⟩ because two of them canceled as a pair*". The lesson completes and progress advances.
- **Freq.:** 1/1.
- **Evidence:** `defects/D05_l3_single_gate_accepted.png`.
- **Source:** the level uses `ValidationMode.finalState` with no gate-count constraint (`qq_level.dart` `evaluateCircuit`). The authored discovery text assumes three gates.
- **Disposition:** fix in M12B (add a minimum-gate constraint, or reword the goal and the discovery). This is a progression bypass of a stated rule; it does not lose progress.

### M12A-D06 — P2 — Native Sandbox measurement can be placed but never executed
- **Feature / device:** Sandbox Composer; phone portrait.
- **Steps:**
  1. Sandbox → 2 qubits.
  2. Tap **M**, tap a slot, choose Place measurement.
- **Expected:** a way to run the circuit, or the M tile not offered on native.
- **Actual:**
  - The Current State panel is replaced by "Circuit contains measurements and has not been executed. Only its initial state is loaded; no final state, Bloch view or sampled probabilities are available yet."
  - Nothing can run the circuit. The wording ("loaded", "yet") comes from the load-recovery path.
  - The measurement persists across restarts.
  - The only armed-state cue on the M tile is a slightly brighter outline (D18).
- **Freq.:** 2/2.
- **Evidence:** `defects/D06_sandbox_measurement_dead_end.png`, `ph_p_11`–`14`.
- **Source:** `quantum_composer.dart` (`onMeasurementTap` for the Sandbox; `if (_circuit.hasMeasurements) return const UnexecutedMeasuredCircuit()`), `widgets/sandbox_load_recovery.dart`. Native measurement execution is a documented deferral (roadmap §6).
- **Disposition:** for 2.6, hide the M tile on native (recommended), or relabel it clearly as "not runnable on mobile yet".

### M12A-D07 — P2 — Tablet layouts leave most of the screen unused (tracked Pixel Tablet issue: confirmed, and it also affects portrait)
- **Feature / device:** lesson and challenge workspaces and home; tablet landscape and portrait.
- **Observed:**
  - **Landscape:** the left column ends after the palette.
    - About 55% of the left column is empty in Lesson 1 and about 30% in L68.
    - The 1-qubit circuit is a strip roughly 100 px tall across a 1280 dp width.
    - Current/Target State panels stretch to full height to show two rows.
  - **Portrait:** the same pattern (`tab_p_01`, `tab_p_10`).
  - **Home (landscape):** the lower two-thirds is empty (`tab_l_01`).
- **Freq.:** deterministic.
- **Evidence:** `defects/D07_tablet_landscape_unused_space.png`, contact sheets 22 and 23.
- **Suspected source:** `QuantumComposer._buildLandscapeComposerLayout` and the portrait branch (`quantum_composer.dart` around lines 1331–1640). They use fixed column ratios and `Expanded` state panels, and the circuit canvas is not given the free height.
- **Assessment:** a focused native fix is appropriate and low-risk:
  - size the state and target panels to their content;
  - give the canvas the remaining height (larger wire pitch, which also eases D02);
  - place Check under the circuit;
  - cap the content width on large tablets.
- **Disposition:** M12B (should-fix). Not a release blocker by itself.

### M12A-D08 — P2 — Screen-reader semantics gaps
- **Observed in the UI Automator semantics tree:**
  - Goal and task text containing TeX is exposed as "Transform  |  into  | ." (L1–L4, M2: "prepared  |  from  | ."). The maths is silent.
  - Locked Journey lesson tiles have **no label** (only unlocked tiles appear).
  - Fixed (non-deletable) gates have no label, so they can't be found by a screen reader.
  - The "Before You Start" body was not in the dump of one dialog (only "Dismiss"), and appeared after a delay in others.
- **Device:** phone and tablet.
- **Disposition:** M12B. Add semantic labels or alternative text for maths (the plain-text form `NativeMathText.plainText` already exists), "Lesson N, locked", and "Fixed gate X on q0". TalkBack itself was not run (§11).

### M12A-D09 — P3 — Release build writes verbose debug logs on every repaint
- **Observed:** one palette drag in the 5-qubit Sandbox produced **666 logcat lines** from the app, including 31 "Painting circuit" traces, "Available gates: [Instance of 'Gate', …]", and circuit dumps (`logs/logcat_release_debugprint_one_drag.txt`).
- **Source:** `debugPrint` in `quantum_composer.dart` (`_runSimulation`, drop handlers) and the circuit painter. `debugPrint` is not stripped in release builds.
- **Impact:** CPU and log noise; circuit content in the system log.
- **Disposition:** M12B. Guard with `kDebugMode` or remove.

### M12A-D10 — P3 — Operator-check failure gives no reason when the displayed state already matches
- **Device:** L68, tablet.
- **Observed:** with X(q1), Current State = Target State = |01111⟩, but Check says only "Not yet: Adjust the gates and try again." The goal does say "tests the complete operator on all 32 inputs".
- **Disposition:** M12B nice-to-have. When `stateMatches && !success` in unitary mode, say that the displayed input matches but other inputs do not.

### M12A-D11 — P3 — Truncation at 1.3× system text (small phone)
- The home Mastery card subtitle truncates and **hides the "n / 48 completed" count**.
- The challenge header truncates to "Mastery Ch…".
- Evidence: `sm_p_05`, `sm_p_08`. M12B: allow two lines, or move the count to its own line.

### M12A-D12 — P3 — Notation and wording details
| Detail | Evidence |
|---|---|
| A ket split across a line break ("between \|" / "00⟩", "\|" / "q1 q0⟩") in Notebook body text | `tab_p_05` |
| \|−i⟩ typeset as "\| − i⟩" (binary-minus spacing) | `sm_p_08` |
| Bloch angle reads "Gate angle: 1π/2" | `ph_p_30` |
| Notebook example illustrations label qubits "Q0" while the text uses q0 (maths should not be uppercased) | `tab_p_06` |
| ASCII "->" in Learning Map concept links; "e^(iγ)" in the Bloch maths text | `ph_p_45`, `ph_p_32` |
| Learning Map concept links stop at "12 -> Mastery" (none for Chapters 13–14) | `ph_p_45` |

### M12A-D13 — P3 — 5-qubit state expression is clipped
- Tablet portrait: "…|00001⟩ + (1" is cut at the panel edge, with no ellipsis or scroll (`tab_p_10`).

### M12A-D14 — P3 — The Operator Matrix scrollbar is drawn over the last matrix row (`ph_p_19`)

### M12A-D15 — P3 — A completed Journey lesson reopens fresh
- No "completed" marker and no stored solution (`ph_p_43`), whereas native Mastery review shows ✓ Completed and the solved circuit (`tab_l_38`).
- Progress is not lost.

### M12A-D16 — P3 — Hints cannot be re-read once all are shown
- The button becomes a disabled "Hint 2/2" (`ph_p_42`).

### M12A-D17 — P3 (partly characterised) — Back on lesson overlays
- On the tablet, after a Discovery Complete card, system Back opened the next lesson's intro card.
- Back on an intro card revealed the lesson workspace underneath instead of leaving.
- Observed in one sequence; not characterised further.

### M12A-D18 — P3 — The armed state of the measurement tile is barely visible (outline brightness only) (`ph_p_11`)

### Defect summary

| Severity | Count | IDs |
|---|---|---|
| P0 | 0 | — |
| P1 | 3 | D01, D02 (P2 on phones), D03 (pre-existing, shared) |
| P2 | 5 | D04, D05, D06, D07, D08 |
| P3 | 10 | D09–D18 |

### Separately classified (not defects)

- **Intentional platform differences:** §3.
- **Existing documented limitations:**
  - no native undo/redo or session adoption (v2.7);
  - no native measurement execution (v2.7);
  - no reduced (mixed) Bloch states;
  - Notebook video UI deferred.
- **Environment limitations:**
  - iOS not buildable with this toolchain (§11);
  - the Android 14 Pixel Tablet AVD was not used;
  - no real devices.

## 9. Usability findings

**First-time learner (phone portrait).**
- Onboarding is clear: Continue Journey, chapter intro card, mystery card, Experiment, workspace with a Goal, Check, and Discovery card.
- The explicit Check model is consistent.
- Drag-to-place is learnable, and drag-off removal is discoverable only through the semantics hint ("Drag outside circuit to remove"). A visible removal affordance would help.
- On a 360×640 dp phone, Check Result sits below the fold and the learner must scroll to find the primary action (`sm_p_02`). This is a P3 observation, not logged as a defect because scrolling works.

**Returning learner.**
- Continue Journey goes straight to the frontier lesson; progress counts are visible.
- Reopening a completed lesson does not show it as completed (D15).
- Mastery is always available and its review mode is good.

**Experienced user (Sandbox).**
- The Composer is coherent for 1–3 qubits.
- At 5 qubits the 40 dp wire pitch is tight, and with D02 the bottom wire is hard to target on tablets.
- The lack of undo makes mistakes expensive (Clear wipes everything). This is the most valuable missing mobile feature.
- The MCX control chooser (pre-selects all, toggle chips, live "Controls: … · Target: …" summary) works well on touch.

**Information density.** Phone portrait is well proportioned. Tablet layouts are under-dense (D07). Mastery task blocks (TASK, CONDITION, DISPLAYED INPUT, helper) are clear and readable.

**Touch targets.**
- Palette tiles are 38 dp on phones and 52 dp on tablets.
- Placed gates are 30 dp at a 40 dp pitch, below the 48 dp guideline. That is acceptable for a canvas, given the drop preview, once D02 is fixed.
- Small icon buttons (non-zero-only checkbox, 33 px) are small.

**Contrast.** Muted grey secondary text on navy (for example "Phase 1 – Guided Discovery" in cyan is fine, and the subtitles are acceptable) was not measured numerically.

## 10. Performance findings

| Measurement | Value | Notes |
|---|---|---|
| First launch after install (tablet, `am start -W`) | 2845 ms | Includes TeX initialisation |
| Cold start (tablet, after force stop) | 661 ms | |
| Warm start (tablet) | 442 ms | |
| Cold start (phone, `am start -S`, three runs) | 1013 / 650 / 957 ms | |
| Cold start offline after process death (phone) | 3646 ms | Single run; likely cold page cache. Not a confirmed regression. |
| 2.5.1 vs 2.6.0 cold start (phone) | 1609 ms (2.5.1 first launch) vs 634 ms (2.6.0 after upgrade) | Not like-for-like |
| Logging per palette drag | 666 lines | D09 |
| Dense 5-qubit state (32 rows), rotation | No visible jank; no exceptions | Subjective |
| Memory | PSS 150.9 MB before a scripted 15× Sandbox open/close loop; 120.3 MB after | **Inconclusive.** The scripted loop left the app part-way through (it ended on the launcher), so the cycles were not all executed. No leak claim either way. |

Frame timing (gfxinfo or the DevTools timeline) was not captured.

## 11. Outstanding verification requirements

1. **iOS and iPadOS: not verified.**
   - `flutter build ios --simulator --debug` on the repository triggered Flutter's automatic project migration (UIScene lifecycle, `AppDelegate.swift`, `Info.plist`, `project.pbxproj`, `Podfile`, `.gitignore`), then failed: deployment target 13.0 is outside Xcode 27.2's supported 15.0–27.2.
   - I reverted every migrated file to `HEAD` and deleted the generated `Podfile.lock`. A copy of it is kept in `logs/`.
   - A second attempt in a scratch worktree, with targets raised to 15.0 (QA-only, never in the repository), failed in Flutter's `debug_unpack_ios` step with a framework-architecture check.
   - **Release risk:** the iOS project needs a deliberate migration (deployment target ≥ 15, UIScene) before any iOS build with the current toolchain. That must happen on the release machine, and then the iPhone and iPad passes must be run.
2. **Android 14 (Pixel Tablet AVD, API 34)** behaviour: re-run the tablet pass on a clean API 34 image, or on the device where the original tablet issue was reported.
3. **TalkBack** walkthrough (D08 is from the semantics tree only).
4. **Journey lessons not played on device:**
   - 6–66 (covered by `levels_test`, `canonical_composer_solution_test` and the release audits in the automated suite);
   - 69–71 (J69 MCX final state, J70 physical state, J71 5-qubit oracle). Chapter 14 completion and the chapter-completion dialog were not reached on device.
5. **Notebook "Open in Bloch Explorer"** for a 1-qubit example; Notebook on phone portrait (covered on tablet portrait only).
6. **Rotation-gate angle dialogs** (Rx/Ry/Rz) in the native Composer.
7. **Gate movement:** moving and duplicating a placed gate within the circuit (only removal was exercised); the CCX dialog.
8. Memory and leak check (the loop must be re-run with verified steps) and frame timing.
9. **Web impact** of D01, D03 and D05, which use shared code or content: check them on web before the web release.

## 12. Recommended native simplifications or omissions

| Recommendation | Rationale |
|---|---|
| **Hide the M (measurement) tile in the native Sandbox** for 2.6 | It cannot run on native (D06). The placed-but-inert state is misleading. Re-enable with native execution in v2.7. |
| **Add native undo** (or at least "remove last gate") before adding more native editing features | Highest-value gap for touch editing. Clear is the only bulk recovery. |
| **Tablet layout: give the circuit the space** | Size the state panels to their content, let the canvas grow, and put Check under the circuit (D07). Simpler and more effective than reproducing the web laboratory. |
| **Label Notebook examples opened in Composer as "Example (not saved)"** | Isolation works, but the screen is titled "Composer" like the Sandbox. |
| **Keep the native Bloch Explorer without measurement** | The current sphere, gates, history and maths dialog suit mobile. Measurement experiments can stay web-only. |
| **Show maths as plain-text semantics** for screen readers | The `NativeMathText.plainText` translator already exists. |
| Consider omitting **Solution Videos** if the playlist is not maintained for Chapters 13–14 | Not verified; flagged as a content check. |
| Five-qubit circuits and MCX on phones | Keep them (they work, and the dialog is good), but fix D02 and give 4–5-qubit canvases a larger wire pitch on tablets. |

## 13. Proposed scope for M12B remediation

**Must fix (release blockers):**
1. D02: pointer-anchored palette drops in `ComposerGatePalette`, plus a native widget test that drops at a finger position on the last wire.
2. D01: M45 condition. Fix the overline rendering or re-author it, and add a check that the rendered SVG contains the bar, or ban `\overline` in native-rendered content.
3. D03: Bloch handedness. Fix the projection, depth sorting and drag inversion together, and adopt the QA harness's determinant test as a permanent test. Verify on web as well.

**Should fix:**

4. D04: render concept intros and hints with the math-aware text widget (J63, J67, M44).
5. D05: Lesson 3 constraint or wording (and audit other "more than / at least / without" goals against their validation).
6. D06: hide the native M tile.
7. D07: tablet layout sizing.
8. D08: semantics labels.
9. D09: strip debug logging from release builds.

**Nice to have:** D10–D18.

**Verification in M12B:**
- iOS and iPadOS build and pass (§11.1);
- an Android 14 tablet pass;
- TalkBack;
- lessons 69–71 and the Chapter 14 completion flow.

## 14. Release readiness recommendation

**NO-GO** for the current native build.

**Evidence for:**
- Stability, persistence, upgrade safety, offline operation and the shared simulation are all good, verified on device and by 2069 passing automated tests.
- No P0 was found.

**Evidence against:**
- **D02** makes the core gesture of every native circuit activity unreliable on tablets. The chosen wire is not the wire that receives the gate, and the bottom wire is nearly unreachable.
- **D01** presents an incorrect formula as the definition of a challenge.
- **D03** shows every rotation on the Bloch sphere turning the wrong way. It is pre-existing and shared, but it is scientific misinformation in a feature v2.6 promotes.
- iOS and iPadOS could not be built or tested.

**Path to release:**
- D01 and D02 are small, local fixes.
- D03 is a contained change to one class plus its tests.
- With those three fixed and re-verified on device, and D06 addressed by hiding the M tile, the Android release would move to **GO WITH KNOWN LIMITATIONS**. The limitations would be the documented native deferrals (no undo, no measurement execution) and the remaining P2/P3 items.
- iOS stays **INSUFFICIENT VERIFICATION** until the iOS project is migrated and tested on the release toolchain.

---

### Appendix A — Contact-sheet inventory (`reports/screenshots/v26_m12a/contact_sheets/`)

Generated with `tools/contact_sheet.sh --manifest …/contact_sheets.manifest`.

| # | Sheet | Layout |
|---|---|---|
| 01 | Navigation, tablet landscape | desktop |
| 02 | Navigation, phone portrait (home, Learning Map) | mobile |
| 03 | Journey lesson 1, tablet landscape (empty check, placement, success) | desktop |
| 04 | Journey Chapter 14 (L67), tablet landscape | desktop |
| 05 | Journey MCX operator check (L68 trap rejected, MCX dialog, success) | desktop |
| 06 | Journey, phone portrait | mobile |
| 07 | Hints and fixed gates, phone | mobile |
| 08 | Mastery 45, tablet landscape | desktop |
| 09 | Mastery, phone portrait (incl. 1.3× text) | mobile |
| 10 | Composer, phone portrait (palette, MCX rejection) | mobile |
| 11 | Composer controlled gates and Operator Matrix, phone | mobile |
| 12 | Composer measurement (D06), phone | mobile |
| 13 | Composer five qubits, tablet (incl. D02 preview) | desktop |
| 14 | Notebook, tablet portrait | desktop |
| 15 | Notebook experiment isolation, tablet portrait | desktop |
| 16 | Bloch, phone portrait | mobile |
| 17 | Bloch global phase and lifecycle, phone | mobile |
| 18 | Phone landscape (incl. D05) | desktop |
| 19 | Small phone | mobile |
| 20 | Small phone, large text | mobile |
| 21 | Upgrade 2.5.1 → 2.6.0 | mobile |
| 22 | Tablet landscape unused space (D07) | desktop |
| 23 | Tablet portrait layout | desktop |
| 24 | Confirmed defects A (D01, D02, D04, D07) | desktop |
| 25 | Confirmed defects B (D03, D05, D06) | desktop |

Finding-to-evidence mapping: `reports/screenshots/v26_m12a/SCREENSHOT_MANIFEST.md`. Use the full-resolution originals and `defects/` crops wherever fine detail matters (D01 overline, D04 TeX, D02 finger position).

### Appendix B — Changes made to the environment during QA

- No tracked file is modified (`git status` clean, apart from this report).
- The temporary tests were moved out of `test/` into `reports/screenshots/v26_m12a/qa_harness/`.
- Scratch worktrees (2.5.1 build, iOS attempt) were removed.
- The keystore reference copied into the 2.5.1 worktree for its signed build was deleted.
- The iOS migration side effects were reverted.
- Both audit AVDs were restored (app uninstalled, display, rotation and font settings reset, adb unrooted).
- The `Pixel_Tablet` AVD was not modified: it was booted and shut down without installing or uninstalling anything.

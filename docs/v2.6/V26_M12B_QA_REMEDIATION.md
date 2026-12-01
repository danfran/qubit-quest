# Qubit Quest v2.6 — M12B: Targeted QA remediation and native stabilisation

**Scope:** remediation of the 18 findings in `V26_M12A_NATIVE_MOBILE_QA.md`.
**Base:** `6c2abc5` (version `2.6.0+37`, unchanged).
**Status:** release candidate for independent retest (M12C). **Not release-ready.** Nothing has been committed, pushed, deployed or published.
**Evidence:** `reports/screenshots/v26_m12b/` (git-ignored); see §17.

---

## 1. Executive summary

**Release blockers.** All three M12A release blockers are corrected and verified:
- in widget tests that use real pointer gestures and rasterised output;
- in the running Android release build (Android 16 tablet and phone, plus a clean **Android 14** Pixel Tablet image);
- where shared, in the running web release.

| ID | Outcome |
|---|---|
| D01 | **Renderer fix, not a content change.** MathJax draws `\overline` inside a nested `<svg>` viewport, which flutter_svg ignores. The same defect also affected the **web** (proven with a web build of `6c2abc5`). `LatexSvgPicture` now flattens nested viewports into clipped groups. The authored condition is unchanged. |
| D02 | **Confirmed.** The native palette (and the web *narrow* palette, which shares the widget) anchored drags at the tile corner. Now anchored at the pointer. The tablet reproduction from M12A now lands on the intended wire. |
| D03 | **Independently confirmed as a genuine reflection** with explicit coordinate conventions (§5). The projection is now an explicit right-handed camera frame. Geometric and right-hand-rule tests use the simulator's own matrices. Native and web are verified visually before and after. Gate matrices and state evolution are untouched. |

**Other findings:**
- **Corrected, with regression tests:** D04, D05, D08–D14 and D17. D06 and D18 are superseded by deliberately removing measurement placement from the native Composer, with a recovery path for saved measured circuits.
- **Improved but needs a product review:** D07, the tablet layout (§6, §19). It is much better, but short (1–2 qubit) lessons still leave the lower half of a tablet screen empty.
- **Deferred:** D15 and D16.

**iOS.**
- **Root cause found:** the toolchain incompatibility comes from Flutter 3.41.9's architecture check calling Xcode 27's `lipo -verify_arch` with two architectures, which the new `lipo` rejects.
- **Builds and launches:** with a deployment target of 15.0 in an isolated worktree, the M12B app builds and launches on an iOS 26.1 simulator.
- **Production iOS project untouched,** as required: no migration was accepted into it.

**Regression and analysis.**
- 12 new regression test files (164 tests).
- Complete suite: **2233 passed, 0 failed, 1 skipped** (the same pre-existing `skip: true`). M12A had 2069.
- `flutter analyze`: the same 37 pre-existing infos, 0 warnings, 0 errors.

## 2. Platform strategy (documentation updates)

The following decisions are now recorded in `V26_ROADMAP.md` §0 (new), §2 (M12A/M12B/M12C rows), §4, §6, §8 and §9 (new), and in `V26_SHARED_ARCHITECTURE.md` §6:

- **Web is the primary platform.**
  - Advanced scientific capabilities and complex experimental workspaces are designed for desktop and laptop.
  - Native constraints do not dictate web functionality or architecture.
  - Responsive web remains usable on small screens without identical desktop features.
- **Native is a curated, mobile-appropriate experience.**
  - Different feature sets are allowed, and native features may be simplified or omitted.
  - Parity is **not** a roadmap requirement.
  - Existing useful native features stay.
  - Anything exposed on mobile must be scientifically correct, usable and complete within its scope.
  - Unfinished features are not exposed merely because the shared domain or the web has them.
- **Shared architecture continues:**
  - simulation and gate definitions;
  - circuit, persistence and validation models;
  - content and scientific analysis;
  - reusable presentation components.

  Sharing a component does not imply an identical user experience.
- **Reclassified as optional future improvements** (no longer v2.7 deliverables): native measurement execution and native `ComposerSession` migration.
- **First deliberate divergence:** `ComposerHostCapabilities.nativeComposer` (`executesMeasurements: false`). This is policy-based exposure, not removal from shared components (§8).

## 3. Initial investigation

- I read the complete M12A report and reviewed its defect crops, originals, logs and the temporary harnesses (`reports/screenshots/v26_m12a/qa_harness`).
- Each diagnosis was re-derived from code before any change.

| Finding | M12A suspected cause | Investigation result |
|---|---|---|
| D01 | Renderer drops the overline | **Confirmed.** I ran flutter_tex's bundled MathJax (`mathjax_core.js`) under Deno to obtain the exact SVG: the bar is a `<use>` of a stretched glyph inside a nested `<svg viewBox>`. Rasterising through flutter_svg shows no ink in the bar rows. Fraction bars are `<rect>`s, which is why they rendered. |
| D02 | Default `childDragAnchorStrategy` | **Confirmed.** `DragTargetDetails.offset` = pointer − anchor = the tile's top-left corner. The canvas treats it as the pointer. Placed-gate drags already used the pointer anchor. The web desktop panel used `_pointerAnchor`. **New finding:** `ComposerGatePalette` is also the web *narrow-layout* palette, which had the same bias. |
| D03 | Reflection in `BlochProjection` | **Confirmed independently** (§5). M12A's determinant sign was correct under the conventions actually used by the painter and the drag inversion. |
| D04 | `Text` in concept/hint dialogs | **Confirmed.** A bounded inventory found the same defect in four further native paths (§7). |
| D05 | No gate-count constraint | **Confirmed.** Lesson 3 offers only X, so valid answers are an odd count ≥ 3 of X gates. |
| D06 | Native M tile without execution | **Confirmed.** `QuantumComposer` is constructed only by native hosts (HomePage, level router, Notebook examples). The web Sandbox uses `ComposerSessionWorkspace` in both layouts. |
| D07 | Fixed ratios and `Expanded` panels | **Confirmed.** On-device verification also exposed a regression in my first fix (§6). |
| D09 | `debugPrint` in hot paths | **Confirmed.** 38 trace calls in the composer, painter, circuit model and level validation. |
| D17 | Partly characterised | **Confirmed as a bounded routing defect** (§11). |

## 4. Defect-by-defect findings and corrections

### D01 — Mastery 45 condition (P1)
- **Cause:** MathJax emits stretchy horizontal constructs (`\overline`, wide accents, extensible arrows) as nested `<svg x y width height viewBox>` viewports. flutter_svg does not render nested `<svg>`.
- **Platforms:** native and **web**.
  - Web before: `web_before_6c2abc5_m45_condition`, condition shown without the bar.
  - Web after: `web_10_m45_condition`.
- **Correction:** `flattenNestedSvgViewports` (`lib/widgets/latex_text.dart`), applied in `LatexSvgPicture`, rewrites each nested viewport as:
  - a translation;
  - a clip path to the viewport rectangle;
  - the viewBox → viewport transform (`xMidYMid meet`).

  SVGs without nested viewports are passed through unchanged. The authored TeX, the challenge objective, the canonical solution and the target unitary are unchanged.
- **Regression tests:**
  - `v26_m12b_math_rendering_test.dart`: MathJax fixtures captured from the bundled MathJax, rasterised through `LatexSvgPicture`. It asserts the bar's ink above q₄, and that the bar is clipped so it doesn't leak over the preceding "·". Mutation check: the two pixel tests fail without the fix.
  - `v26_m12b_scientific_regression_test.dart`, Mastery 45 group:
    - the canonical circuit's operator on all 32 inputs (q3 flips exactly when q0 = 1, q2 = 1 and q4 = 0: four activations);
    - the target unitary encodes the same condition;
    - the displayed input satisfies it;
    - X(q3), which matches only the displayed input, is rejected.
- **Verified on:**
  - Android 16 tablet landscape (`tab_l_10`) and Android 14 tablet (`a14_tab_l_10`, then solved end to end, `a14_tab_l_12`);
  - phone: the screen reader hears "q 3 maps to q 3 XOR (q 0 times q 2 times not q 4)";
  - web (`web_10`).
- **Adjacent:** fraction and radical fixtures are unchanged (pass-through test).

### D02 — Native palette drop position (P1)
- **Correction:**
  - `ComposerGatePalette` uses `paletteDragAnchorStrategy` (offset zero, so the pointer is the hot spot);
  - the feedback tile is painted centred on the pointer;
  - the same applies to the measurement tile.

  No canvas code changed, so the preview and the commit use one resolution path, as before. Placement constraints, fixed-gate protection, availability, CX/CY/CZ auto-control, the 3+-qubit control dialog and the MCX chooser are untouched.
- **Web impact:**
  - the desktop palette panel is unchanged (it already anchored at the pointer; `web_11` lands on q3 under the pointer);
  - the web narrow palette inherits the correction.
- **Regression test:** `v26_m12b_native_palette_drop_test.dart` (33 tests).
  - Every drag is a real `TestGesture` from the tile centre; no slot callback is invoked.
  - Covered:
    - phone portrait/landscape and tablet portrait/landscape;
    - first, middle and last wires;
    - quarter-pitch-off drops;
    - later columns;
    - two-qubit CX (dropped wire = target);
    - MCX (the chooser proposes the dropped wire as target; Cancel leaves the circuit unchanged);
    - cancelled and off-canvas drags;
    - a horizontally scrolled long circuit.
  - Mutation check: restoring the default anchor fails every tablet case and the phone quarter-pitch cases, exactly M12A's "tablet always, phone intermittently".
- **Device verification:**
  - Android 16 tablet:
    - X → q4 (`tab_l_20` preview under the finger, `tab_l_21`, semantics "Gate X, on q4, step 1");
    - CX → **target q1** (`tab_l_33`; M12A: q0);
    - seven drops onto a 5-qubit Sandbox in portrait (`tab_p_10`).
  - Android 14 tablet: canonical M45 built entirely by drags.
  - Phone: Lesson 3 and the Sandbox.
- **Other hosts:**
  - all native hosts use the same widget (Journey, Mastery, Sandbox, Notebook examples: `tab_l_40`);
  - measurement placement is no longer offered on native (D06).

### D03 — Bloch projection (P1) — see §5

### D04 — Raw TeX in native introductions (P2)
- **Correction:** `MathAwareText` (`latex_text.dart`) keeps plain prose as `Text` and typesets strings with delimited maths via `LatexText`. It is used in:
  - the Composer "Before You Start" dialog and hints (J63, J67, M44);
  - and, from the bounded inventory (§7):
    - the McqScreen intro callout (J61, J64–J66);
    - the explanation card (J61);
    - MCQ answer options (J61 option `\([0,0,1,0]\)`);
    - mystery/discovery cards (J64, J66).

  Long display maths uses `minimumDisplayMathScale: .7` with the existing horizontal fallback. Dialogs scroll as before.
- **Regression test:** `v26_m12b_native_math_text_test.dart`. It pumps real J63/J67/M44, J61 and J64/J66 and asserts that no visible text run contains TeX source.
- **Device:** `tab_l_30_l67_concept_intro_rendered`. The inline maths renders slightly smaller than the prose: readable, but noted (§19).

### D05 — Lesson 3 constraint (P2)
- **Correction:** a reusable, optional `ComposerLevel.minimumLearnerGates`.
  - It counts only learner-added (deletable) gates.
  - It is evaluated **only after** the validation mode succeeds, so it never relaxes the scientific check.
  - It reports through the existing `explicitConstraint` / `explicitConstraintMatches` fields.
  - Default `null`; only Lesson 3 sets it (2).
  - Both `ComposerLevel` copy helpers in `qq_levels.dart` carry the field.
- **Explanation:** shared `composerCheckFailureMessage` ("Your circuit reaches the target, but this activity asks you to add more than one gate…"). It is now used by web `ExerciseCheckFeedback` and by the native Check.
- **Success text:** the discovery and solution text now describe any accepted route ("an odd number of X gates…").
- **Existing completions:** not revoked. Progress is never re-validated, and a test loads a state with Lesson 3 completed.
- **Constraint audit** (all Journey and Mastery Composer tasks: "more than", "at least", "exactly", "without", "only", "fewer", "at most"):

  | Activity | Authored constraint | Enforcement | Result |
  |---|---|---|---|
  | J3 | more than one gate | none (before M12B) | **Fixed** |
  | J17 / J18 | using only H and Z / H and X | palette contains only those gates | consistent |
  | J29 | reusable SWAP using only CX | palette CX; `unitary` | consistent |
  | J68, J71, M45 | exactly when… / exactly the input | `unitary` (all inputs) | consistent |
  | M27 | without a T† gate | T† not in palette; `physicalState` | consistent |
  | M29 | without a direct CZ gate | palette H, CNOT; `unitary` | consistent |
  | J6, J7, J16, J42, J46, J47, J48 | conceptual wording ("without changing its measurement", "no more likely") | `finalState` / `unitary` | not constraints on construction; consistent (J46 also reviewed in M12A) |

- **Tests:** `v26_m12b_check_constraints_test.dart` covers:
  - 0, 1, 2, 3, 4 and 5 X gates (only 3 and 5 succeed; 1 reports the constraint, the others the state mismatch);
  - fixed gates not counted;
  - the constraint declared on Lesson 3 only;
  - the completion kept;
  - the native Check widget with one X (rejected, message shown) and with three (unlocks Lesson 4).
- **Verified:** phone (`ph_p_10`, `ph_p_11`) and web (`web_22`, `web_23`).

### D06 — Native measurement exposure (P2) — see §8

### D07 — Tablet layouts (P2) — see §6

### D08 — Accessibility semantics (P2)
- **Formulas:** `LatexText` wraps any string containing maths in a `Semantics` label from `mixedTextSpeech` (`lib/utils/math_speech.dart`). It keeps signs ("minus"), imaginary units, kets ("ket 0 1"), fractions ("over"), roots, exponents ("to the power"), negation ("not q 4"), ⊕ ("XOR") and arrows. Raw TeX is never exposed. This covers goals, tasks, Mastery evidence, intros and hints.
- **Locked tiles:** labelled "Lesson N, locked" / "Challenge N, locked". The Mastery completion check is labelled "completed".
- **Gates:**
  - fixed gates always have a semantics node ("Fixed gate H", value "on q1, step 1"), even without a drag-attempt callback, which was why they were missing on native;
  - placed gates keep their label and gain a position value ("control q0, target q2, step 2", "controls q0, q2, q4, target q3, step 2").
- **Dialogs:** the "Before You Start" body is now in the tree. UI Automator shows the text, where M12A saw only "Dismiss".
- **Tests:**
  - `v26_m12b_semantics_test.dart`: locked lesson, goal in words, fixed/placed gate values;
  - `v26_m12b_native_math_text_test.dart`: speech for every authored formula contains no `\` or `{`.
- **On device:** UI Automator dumps confirm, for example, "Reach ket 1 from ket 0 after adding more than one gate".
- **Not done:** TalkBack itself was **not** run. This is verified at the semantics-tree level only.

### D09 — Release logging (P3)
- **Correction:** 38 trace calls now go through `qqTrace(() => …)` (`lib/utils/qq_trace.dart`). This is compiled out unless `kDebugMode`, and the message closure is never evaluated in release. That covers repaints, simulation dumps, placement and palette traces, and validation-failure dumps.
- **Kept:** the genuine error diagnostics ("Circuit simulation blocked…", the Sandbox open failure, the review and URL failures, startup telemetry).
- **Verified on the release APK** (5-qubit Sandbox, one palette drag): **0 app log lines** (`logs/logcat_release_one_drag_m12b.txt`), against **666** in M12A. Startup diagnostics still appear.

### D10 — Operator feedback (P3)
- **Correction:** when `validationMode == unitary` and `result.stateMatches` but not `success`, the message is "The displayed input produces the correct result, but your circuit does not implement the required transformation for every input. This activity checks every input state, not only the one shown." It is derived from the actual result.
- **Unchanged:** the exact-state, global-phase and generic operator messages.
- **Verified:** native (`tab_l_22`), web (`web_12`) and tests.

### D11 — Large text (P3)
- **Home:**
  - the Mastery subtitle puts the count first ("0 / 48 completed • Test and combine…");
  - subtitles may use two lines;
  - fixed-height grid tiles scale with the text scaler.
- **Mastery header:** the title wraps (up to three lines) and the subtitle gives up lines first. Only if the wrapped title cannot fit does it shorten to "Challenge N", then "#N", with the full title kept in semantics. The text scale is never reduced.
- **Composer headers:** use the same shortening fallback (`ActivityIdentityTitle`).
- **Tests:** `v26_m12b_large_text_test.dart` at 1.0, 1.3 and 1.6. Widget tests use the square-glyph test font, so real-font fit was checked on device.
- **Device, small phone at 1.3× and 1.6×:** the count is visible and the header reads "Mastery / Challenge 2" (`sm_p_01`–`sm_p_04`). Android 14+ scales large text non-linearly, so 1.6× looks close to 1.3×.

### D12 — Notation (P3)

| Item | Correction |
|---|---|
| \|−i⟩ typeset "\| − i⟩" | `LatexText.unaryKetSigns` braces a sign that opens a ket label at render time (`\|{-}i\rangle`). Authored content is unchanged; a frozen content snapshot test pins it. Native and web both benefit. `NativeMathText.plainText` maps `{-}` → −. |
| "Gate angle: 1π/2" | `formatGateAngle`: π/2, −π/2, 3π/4, using a true minus. |
| Q0 vs q0 in Notebook examples | lowercase; MCX steps now list every control (previously they showed the target only). |
| Ket broken across lines in Notebook prose | `keepKetsTogether`: word joiner after `\|` and no-break spaces inside the label. |
| ASCII `->` on the Learning Map | `displayLabel` with "→". The internal `label` is unchanged because a test pins it. |
| `e^(iγ)` in Bloch maths | "eⁱᵞ" (Unicode superscript). Kept as plain `Text`, because an existing test finds that sentence. |
| Learning Map links for Chapters 13–14 | **Not added.** The curriculum defines only linear chapter prerequisites, and no document authors a concept association for 13 or 14. Recorded as a design decision (roadmap §9). |

Tests: `v26_m12b_notation_test.dart`.

### D13 — Dense state expressions (P3)
- **Correction:** opt-in `StateVectorDisplay.wrapStateExpression` reuses the shared structured-layout expression: whole terms only, a collapsed view with "Show all N terms", and a copy button. It is enabled for 3+ qubits on tablet layouts.
- **Phones** keep the single horizontally scrollable line. An existing test pins phone panel heights, and M12A observed clipping on tablets only.
- **Verified:** `tab_p_10` (32 terms; (1/8 + i/8) = e^{iπ/4}/√32 correct).

### D14 — Operator Matrix scrollbar (P3)
- **Correction:** a 16 dp strip under the matrix reserved for the always-visible horizontal scrollbar; the vertical scroll ends above it.
- **Verified:** 2 qubits on a phone (`ph_p_30`). The matrix is a TeX webview, so there is no widget test. **The 5-qubit maximum and landscape were not checked on device** (M12C).

### D17 — Back navigation (P3)
- **Diagnosis:** a reproducible usability defect in route handling. It does not change progress, because completion is recorded before the card. "Continue Journey" on the Discovery card, "Experiment" on the mystery card and "Continue Journey" on chapter-complete all popped `null`, exactly as system Back does. `_playLevelSequence` treated both as "continue":
  - Back on Discovery opened the next lesson's mystery card;
  - Back on a mystery card opened the workspace.
- **Correction:** the forward buttons pop `true`, and Back (`null`) ends the chain and returns to the catalogue. "Before You Start" stays a dismissible modal over the workspace, which is intended and unchanged.
- **Tests:** `v26_m12b_back_navigation_test.dart`, driving the real HomePage with `handlePopRoute`.
- **Device:** phone (`ph_p_12`, `ph_p_14`).
- **Not changed:** the one-time chapter intro screen. Back there still proceeds, as before, because its seen-flag is written before display.

### D15, D16 — Deferred
Out of M12B scope (redesigned completed-lesson review, and hint history). Recorded in roadmap §9.

### D18 — Superseded
The native M tile no longer exists (D06).

## 5. Bloch projection investigation (D03)

**Conventions of the original code (`8b610a9`…`6c2abc5`):**
- **Bloch space:** +X = |+⟩, +Y = |+i⟩, +Z = |0⟩, X × Y = Z (right-handed; `BlochState`, simulator matrices).
- **Camera rotation:** `_rotate` = Rx(pitch) · Rz(yaw). Both are proper rotations, so `(r1, r2, r3)` is right-handed.
- **Screen:** pixel x = centre + r1·R (right). Pixel y = centre − r3·R, so with pixel y growing downwards, **screen up = +r3**.
- **Depth:** `r2`. The painter draws `depth ≥ 0` with the bright "front" paint and dims `depth < 0`, and `stateForPoint` reconstructs the grabbed point with `r2 = +√(1 − x² − z²)`. Both say **+r2 = toward the viewer**.
- **Result:** the drawn frame (right, up, toward) = (r1, r3, r2), an odd permutation of a right-handed frame, so det = −1. The M12A determinant test used these same conventions and is correct.
- **Concrete:** at yaw = pitch = 0 the drawing shows X right, Y toward the viewer and Z up. Right × toward = **down**, not up.
- **Independent check:**
  - Rz(π/2)|+⟩ = |+i⟩ (simulator matrix). With the default camera above the equator, the drawn path went from +X (back-right) to +Y (front-right): clockwise seen from +Z, which violates the right-hand rule.
  - Ry(π/2)|0⟩ = |+⟩ and Rx(π/2)|0⟩ = |−i⟩ were likewise drawn with the wrong sense.
  - The pre-M12B web build shows the same mirror (`web_before_6c2abc5_bloch_S_preview`).
- **Conclusion:** M12A's diagnosis is **confirmed; the reflection is real.**

**Corrected projection (`BlochProjection`, conventions documented in its doc comment):**
- **Camera position:** on the unit sphere at azimuth α = −yaw (from +X toward +Y) and elevation = pitch (positive = above the equator).
- **Frame:**
  - `toward = (cos p cos α, cos p sin α, sin p)`;
  - `right = (−sin α, cos α, 0)`;
  - `up = toward × right = (−sin p cos α, −sin p sin α, cos p)`.

  Hence **right × up = toward** (right-handed).
- **Canvas:** point = centre + (right·R, −up·R). `depth` = the toward component (≥ 0 is near, drawn bright).
- **Inverse:** `stateForPoint` inverts on the near hemisphere (toward = +√…). A drag outside the silhouette is projected radially to the rim, and the global phase is passed through unchanged.
- **Default camera:** values unchanged (yaw −0.55, pitch 0.32). They now give the textbook view: +X toward the viewer and lower left, +Y right, +Z up, the camera 18° above the equator (`ph_p_40`, `web_30`).
- **Orbit gesture:** now direct manipulation on both axes; the near surface follows the finger.
  - Horizontal: dragging right moves the near surface right. Previously, because of the mirror, it moved left.
  - Vertical: the sign is changed so that dragging down raises the camera. This is a deliberate, documented interaction change (§19), not a second reflection.
- **Unchanged:** gate matrices, `BlochState`, `BlochRotation` (Rodrigues), global-phase tracking, M11F full-angle paths (2π/4π), history and replay data.

**Consumers:** all draw through `BlochProjection`, so all are corrected consistently:
- the native Bloch Explorer;
- the web Bloch laboratory;
- the Composer / inspector Bloch summary (`quantum_inspector_views`, `BlochCamera(zoom: 1.15)`);
- Notebook Bloch explorations;
- preview paths, applied/replayed paths, axis and measurement-basis highlighting, outcome markers and pole labels.

The gate-inspector icon (`gate_educational_visual.dart`) is a schematic oblique drawing (X right, Y receding upper-left, Z up). It is right-handed and was left unchanged.

**Permanent tests (`v26_m12b_bloch_geometry_test.dart`, 26 tests, six cameras including extreme pitch):**
- the frame is orthonormal and right × up = toward;
- the projected axes have det = +1;
- the default camera gives the textbook view (+X near, lower left; +Y right; |0⟩ top; camera above);
- the simulator matrices give H|0⟩ = |+⟩, S|+⟩ = |+i⟩, Rz(π/2)|+⟩ = |+i⟩, Rx(π/2)|0⟩ = |−i⟩ and Ry(π/2)|0⟩ = |+⟩, and the drawn `BlochRotation` endpoint matches each;
- **right-hand rule on screen:** every segment of each quarter-turn path turns counter-clockwise when the camera is on the +axis side and clockwise from the −axis side;
- near/far depth;
- the drag round trip (200 random states × 6 cameras, 1e-6);
- rim projection and global-phase preservation;
- the orbit follows the finger in four directions.

The temporary M12A handedness harness is superseded: its determinant check is included, now with documented conventions.

**Visual verification:**
- native phone: `ph_p_40`–`42` (H, then S: front-left +X → right +Y, counter-clockwise from above);
- web: `web_30`–`34` against `web_before_6c2abc5_bloch_S_preview`.

## 6. Native tablet layout (D07)

**Changes (`QuantumComposer`):**
- **Tablet layouts** (width ≥ 720 dp and height ≥ 560 dp) display the circuit at a scale of 1.0–1.5×, through the canvas's existing `scale` support. Wire pitch and gates grow, and hit-testing follows the transform.
- **Landscape:** the scale is limited by the height actually left for the circuit.
  - The first implementation used the screen height, and on device Mastery 45's tall task panel clipped **q4**. That was caught on device, fixed, and is now covered by a test with the real M45 presentation (mutation-checked).
  - The result panels use `StateVectorDisplay.shrinkToContent` inside `Flexible`. They take the rows they need and scroll beyond that, and Check Result follows them instead of being pinned to the screen bottom.
  - Content is capped at 1200 dp and centred on very wide displays.
- **Portrait tablets** use the stacked layout:
  - a full-width circuit and a larger palette;
  - current and target states side by side, each capped at 30% of the height with internal scrolling, so Check Result stays on screen with 32-row states.
- **Phones:** unchanged (scale 1.0; verified by test and on device).
- **Test seam:** the legacy `quantum_composer_editing_test.dart` addresses slots in the 100% geometry at a 1200×800 viewport (now a tablet layout). It pins that geometry with a documented `@visibleForTesting` override, `debugQuantumComposerCircuitScale`, following the existing `debugClassicSandboxLayout` precedent. Its assertions are unchanged. Scaled editing is covered by the D02 and layout tests, including moving a placed gate at 1.5×.

**Tests:** `v26_m12b_native_layout_test.dart`:
- scale per device class;
- 1, 2, 3 and 5 qubits at five sizes without overflow, all wires inside the card, Check on screen on tablets;
- content-sized panels;
- 5-qubit scrolling;
- the stacked portrait;
- the width cap;
- M45 with all five wires visible;
- D13 wrapping on tablets and the single line on phones;
- a placed-gate move at 1.5×.

**Device evidence:**
- before/after `tab_l_05` → `tab_l_41` (Lesson 1) and `tab_l_22` → `tab_l_31` (L67);
- `tab_l_10` (M45);
- `tab_p_01` (L67 portrait), `tab_p_10` (5-qubit portrait);
- `a14_tab_l_10`;
- `tab_l_40` (Notebook example).

**Assessment:**
- The specific M12A complaints are resolved: stretched two-row panels, a thin circuit strip, an unreachable bottom wire, and Check Result far from the activity.
- However, short 1–2-qubit activities still leave roughly the lower half of a tablet screen empty. Filling it would need a design decision, for example a larger maximum scale, vertical centring or a different composition. That is beyond a bounded fix.

**Tablet Home:**
- The tablet home grid was inspected (`tab_l_01`).
- The unused lower area remains. Fixing it needs a navigation-level design, so it was not changed.

## 7. Bounded inventory of native maths rendering paths
- **TeX-bearing fields across Journey and Mastery:**
  - 54 Composer tasks;
  - Composer intros J63, J67, M44;
  - ConceptCheck intros J61, J64, J65, J66;
  - mysteries J64, J66;
  - solution J61;
  - one MCQ option set (J61).
- **Native render paths:**
  - **already math-aware:** goal banner, Mastery evidence, MCQ task;
  - **were plain `Text`:** Composer intro and hint dialogs, McqScreen intro callout, explanation card, answer options, and the mystery/discovery card body. All are now `MathAwareText`.
- `QubitQuestCallout` (Mastery concept-check intros) has no TeX-bearing content today; not changed.

## 8. Native feature exposure, persistence and recovery (D06)
- **Policy:** `ComposerHostCapabilities` (`lib/models/composer_host_capabilities.dart`), with the default `QuantumComposer.capabilities = nativeComposer` (no measurement execution). The M tile is offered only if `capabilities.exposesMeasurementPlacement`.
- **Unchanged shared parts:** `ComposerGatePalette`, the measurement model, simulator, sampling and persistence. The web laboratory Composer still offers M (`web_40`). The native measurement lessons (`MeasurementLabScreen`) are unaffected.
- **Saved measured circuits (pre-M12B Sandbox):**
  - restored exactly as saved, and never simulated while measurements are present;
  - the state panel is replaced by `UnexecutedMeasuredCircuit` with an explanation: "Measurements can be run in the web version… not in the mobile app…";
  - **Remove measurements** opens a confirmation, then removes only the measurement operations (`removeMeasurementWithOutcome`, the circuit's existing edit path);
  - gates stay in place and in order, and the circuit is persisted as a unitary program.
  - **Cancel** keeps everything, including the stored record.
- **Tests:** `v26_m12b_native_measurement_exposure_test.dart`:
  - no tile for any native ownership;
  - a capable host still offers it;
  - notice and no simulation;
  - cancel keeps the record;
  - removal keeps the gate order and persists;
  - the reopened circuit gives the correct amplitudes.
- **Device (upgrade path):**
  1. 6c2abc5 release: H(q0), X(q1), M(q0) saved (`ph_p_20`).
  2. M12B release installed over it: notice shown (`ph_p_21`).
  3. Confirm (`ph_p_22`): state (|10⟩+|11⟩)/√2 shown (`ph_p_23`).
  4. Force-stop and reopen: the same unitary circuit (`ph_p_24`).

## 9. Shared web impact

| Change | Web effect | Verified |
|---|---|---|
| D01 nested SVG flattening | **Fixes the same defect on web** | `web_before_…` vs `web_10` |
| D03 projection | **Fixes the mirrored sphere on web**; textbook default view; orbit drag follows the finger | `web_30`–`34` |
| D05 constraint and shared message | Lesson 3 enforced on web | `web_22`, `web_23` |
| D10 message | Web explains the displayed-input case | `web_12` |
| D02 anchor | Desktop panel unchanged; narrow palette now pointer-anchored | `web_11`; existing web suites pass |
| D08 maths semantics | Web `LatexText` gains spoken labels | suites pass |
| D12 unary ket sign | Web \|−i⟩ spacing improves | test |
| D06 capability | None (web keeps measurement) | `web_40` |

## 10. Changed files

**New (lib):**
- `models/composer_check_feedback.dart`
- `models/composer_host_capabilities.dart`
- `utils/math_speech.dart`
- `utils/qq_trace.dart`

**Modified (lib):**

| Area | Files |
|---|---|
| Models | `models/qq_level.dart` (constraint, `qqTrace`); `models/qq_levels.dart` (Lesson 3 constraint and wording, copy helpers); `models/quantum_circuit.dart` (traces) |
| Screens | `screens/quantum_composer.dart`; `screens/home_page.dart`; `screens/learning_flow_widgets.dart`; `screens/mcq_screen.dart`; `screens/learning_map_screen.dart`; `screens/operator_matrix_dialog.dart`; `screens/web_exercise_workspace.dart` (delegates the message) |
| Widgets | `widgets/bloch_sphere_panel.dart`; `widgets/bloch_explorer_panels.dart`; `widgets/composer_gate_palette.dart`; `widgets/composer_circuit_canvas.dart`; `widgets/executable_notebook_example_view.dart`; `widgets/latex_text.dart`; `widgets/level_type_headers.dart`; `widgets/native_math_text.dart`; `widgets/quantum_circuit_painter.dart`; `widgets/sandbox_load_recovery.dart`; `widgets/state_vector_display.dart` |

**Tests:**
- 12 new `test/v26_m12b_*.dart` files;
- `test/fixtures/mathjax/` (five MathJax SVGs and a README);
- `test/quantum_composer_editing_test.dart`: +5 lines, the documented 100% scale pin, with no assertion changed.

**Docs:**
- `docs/v2.6/V26_ROADMAP.md`, `docs/v2.6/V26_SHARED_ARCHITECTURE.md`;
- this report;
- `V26_M12A_NATIVE_MOBILE_QA.md` (untracked, from M12A).

**Not changed:** version and build number, the `ios/` and `android/` projects, simulation mathematics, progression rules, and other activities' content.

## 11. Permanent regression tests added

| File | Tests | Covers |
|---|---|---|
| `v26_m12b_math_rendering_test.dart` | 5 | D01 |
| `v26_m12b_scientific_regression_test.dart` | 18 | M12A scientific harness made permanent, plus M45 on all 32 inputs |
| `v26_m12b_native_palette_drop_test.dart` | 33 | D02 |
| `v26_m12b_bloch_geometry_test.dart` | 26 | D03 |
| `v26_m12b_native_math_text_test.dart` | 10 | D04, D08 speech |
| `v26_m12b_check_constraints_test.dart` | 15 | D05, D10 |
| `v26_m12b_native_measurement_exposure_test.dart` | 7 | D06 |
| `v26_m12b_native_layout_test.dart` | 32 | D07, D13 |
| `v26_m12b_semantics_test.dart` | 3 | D08 |
| `v26_m12b_large_text_test.dart` | 7 | D11 |
| `v26_m12b_notation_test.dart` | 5 | D12 |
| `v26_m12b_back_navigation_test.dart` | 3 | D17 |

Total: **164 tests, all passing.** Mutation checks (fix reverted, test fails) were run for D01, D02, D07/M45 and D03; the D03 one comes from the M12A harness log on the original code.

## 12. Test results

**Focused runs** during each correction, including all neighbouring suites:
- Bloch: 186 and 175;
- palette and composer: 454;
- Sandbox and measurement: 257;
- levels, canonical and web feedback: 311;
- layout: 227;
- header and identity suites.

**Complete suite (final regression):** 2233 passed, 1 skipped, 0 failed (`logs/flutter_test_full.txt`). The skip is the pre-existing `journey_shell_inspector_resize_test` (`skip: true`).
- An earlier full run, made before the last fixes, found three regressions caused by M12B changes. Each was resolved without changing the existing assertions:
  - the eⁱᵞ sentence (kept as `Text`);
  - the phone panel height (wrapping limited to tablets);
  - the M14 header text at 1.3× (wrapping instead of shortening).
- After that final run, three unused imports in new M12B test files were removed and those files re-run (20/20).

## 13. Static analysis
`flutter analyze`: 37 issues, all info-level and all pre-existing (identical to M12A). **0 warnings, 0 errors** (`logs/flutter_analyze.txt`).

## 14. iOS compatibility findings

| Item | Finding |
|---|---|
| Deployment target | `IPHONEOS_DEPLOYMENT_TARGET = 12.0` (Runner), `MinimumOSVersion 12.0`; the Podfile platform line is commented out (`12.0`) |
| Xcode | 27.2 accepts 15.0–27.2 |
| Flutter auto-migration (3.41.9) | Changes 8 tracked files and creates `Podfile.lock` (`logs/ios_flutter_auto_migration.diff`): UIScene lifecycle (`FlutterSceneDelegate` in `Info.plist`; `AppDelegate` gains `FlutterImplicitEngineDelegate`); Swift Package Manager integration (`project.pbxproj`, scheme, workspace, `.gitignore .build/`); target 12.0 → 13.0; `MinimumOSVersion` removed |
| Attempt 1 (as is) | Fails: targets 12.0/13.0 are outside 15.0–27.2, for Runner and Pods |
| Attempt 2 (target 15.0 in Runner and in Pods `post_install`) | All native code compiles, then `debug_unpack_ios` fails: "Flutter.framework does not contain architectures 'arm64 x86_64'", while `lipo -info` lists both. **Root cause:** Xcode 27's `lipo -verify_arch` accepts only one architecture ("requires exactly one input file"). Each architecture verifies alone. This is a Flutter tooling × Xcode incompatibility, not an app defect. |
| Attempt 3 (`EXCLUDED_ARCHS` x86_64) | No effect: `flutter build ios --simulator` passes both architectures explicitly |
| Attempts 4–5 (`flutter run`, active architecture only, iPhone 15, iOS 26.1) | **Builds, installs and launches**, first at 6c2abc5 and then with the M12B `lib/`. Startup telemetry is normal. Home renders (`ios_01`). |

- **Environment:** all of this was done in a scratch worktree, which is now removed. The production `ios/` directory is untouched (`git status` clean for `ios/`). The simulator app was uninstalled afterwards.
- **Proposed changes (each needs a separate decision):**
  1. **Raise the minimum iOS to 15.0.** Xcode 27 requires it, and it drops iOS 12–14 devices. Set it in `project.pbxproj` (three configurations) and the Podfile (`platform :ios, '15.0'`), and force Pods targets to 15.0 in `post_install`.
  2. **Accept Flutter's UIScene and SwiftPM migration deliberately** on a branch, review the eight-file diff, and run the iOS smoke test.
  3. **Simulator builds:** until Flutter is updated, use `flutter run` / single-architecture builds. Device and archive builds (arm64 only) are expected to avoid the check, but that is **not verified** (no signing identity was used).
  4. **Re-check after the next Flutter stable upgrade.**
- **Status:** iOS functional testing (iPhone and iPad passes) has **not** been performed. iOS remains insufficiently verified.

## 15. Native application verification (Android release APK)

| Environment | Scenarios |
|---|---|
| `inc_audit_api36_tablet` (Android 16), landscape and portrait | D01 M45; D02 X → q4 and CX → q1 with preview screenshots; D07 L1/L67/M45/Notebook example/5-qubit Sandbox; D10; D04 L67 intro; D13; D09 logcat; D08 dumps |
| `inc_audit_api36_phone` (Android 16) | D05 Lesson 3 (1× and 3× X); D17 Back on Discovery and mystery; D06 legacy upgrade, recovery and restart; D14 matrix; D03 Bloch H → S, angle π/2 |
| Same phone at 360×640 dp | D11 at 1.3× and 1.6× (home, M2 header, \|−i⟩) |
| **`m12b_api34_tablet` (new, clean Android 14 image, Pixel Tablet geometry)** | First launch 993 ms; M45 condition and layout; **M45 solved end to end** (X, MCX chooser with q1 deselected, X; "Challenge Complete"); force-stop, then progress persisted ("1 / 48 completed"); portrait home |

- **Isolation:** test data was isolated. Rooted Google-APIs audit images were seeded with M12A's canonical progress record; the Android 14 image used a clean install.
- **Existing `Pixel_Tablet` AVD:** **not touched.**
- **Cleanup:**
  - the app was uninstalled from all emulators;
  - rotation settings were reset, and the audit images unrooted and shut down;
  - the new `m12b_api34_tablet` AVD is **kept** for M12C. It is an addition to the environment: delete it with `avdmanager delete avd -n m12b_api34_tablet` if it isn't wanted.
- **A signing config was briefly copied** (`android/key.properties`) into the scratch worktree to build the 6c2abc5 release APK for the upgrade test, and deleted immediately.

## 16. Web application verification
- **Setup:** `flutter build web --release`, served locally, driven by headless Chrome with an isolated profile through the DevTools protocol (`qa_harness/web/`). Progress was seeded into that profile's `localStorage` only.
- **Verified:**
  - M45 condition (before/after);
  - pointer placement on q3 in the desktop palette (unchanged);
  - D10 message;
  - Lesson 3 rejection and acceptance;
  - Bloch laboratory: H, then S, with the predicted path and applied state |+i⟩, before/after;
  - Composer still offers measurement.

## 17. Screenshot and log locations
`reports/screenshots/v26_m12b/`:
- 55 original screenshots;
- `before_m12a/` (12 unmodified M12A originals);
- `contact_sheets/`: 12 sheets, 15 pages, from `contact_sheets.manifest`;
- `SCREENSHOT_MANIFEST.md`;
- `logs/`;
- `qa_harness/`.

**Contact sheets:**

| Sheet | Content |
|---|---|
| 01 | D01 M45 condition, native and web (compare, 2 pages) |
| 02 | D02 pointer drop on the tablet (compare, 2 pages) |
| 03 | D03 Bloch, native before/after |
| 04 | D03 Bloch, web before/after |
| 05 | D04 and D10: maths and operator feedback |
| 06 | D05 and D17: Lesson 3 and Back on the phone |
| 07 | Web: Lesson 3, Bloch, measurement |
| 08 | D06 measured-circuit recovery |
| 09 | D07 tablet layout before/after (2 pages) |
| 10 | D07 and D13: tablet portrait and Android 14 |
| 11 | D11 and D14: small phone, large text, matrix |
| 12 | iOS launch smoke |

## 18. Disposition of M12A findings

| ID | Sev. | Status | Regression test | Original reproduction re-run |
|---|---|---|---|---|
| D01 | P1 | **Fixed and verified by implementation testing** | `v26_m12b_math_rendering_test`, `v26_m12b_scientific_regression_test` | Yes: Android 16 and 14 tablets, web |
| D02 | P1 | **Fixed and verified by implementation testing** | `v26_m12b_native_palette_drop_test` | Yes: L67 CX onto q1 (target q1), X → q4 |
| D03 | P1 | **Fixed and verified by implementation testing** (diagnosis confirmed) | `v26_m12b_bloch_geometry_test` | Yes: H, then S on phone and web |
| D04 | P2 | **Fixed and verified by implementation testing** | `v26_m12b_native_math_text_test` | Yes: L67 intro |
| D05 | P2 | **Fixed and verified by implementation testing** | `v26_m12b_check_constraints_test` | Yes: phone and web |
| D06 | P2 | **Superseded by deliberate feature removal** (with saved-circuit recovery) | `v26_m12b_native_measurement_exposure_test` | Yes: upgrade path |
| D07 | P2 | **Fixed but further device verification required** (and a design review for short activities) | `v26_m12b_native_layout_test` | Yes: tablet landscape and portrait, Android 14 |
| D08 | P2 | **Fixed but further device verification required** (TalkBack not run) | `v26_m12b_semantics_test`, `v26_m12b_native_math_text_test` | Semantics dumps |
| D09 | P3 | **Fixed and verified by implementation testing** | release logcat (0 vs 666 lines) | Yes |
| D10 | P3 | **Fixed and verified by implementation testing** | `v26_m12b_check_constraints_test` | Yes: native and web |
| D11 | P3 | **Fixed and verified by implementation testing** | `v26_m12b_large_text_test` | Yes: 1.3× and 1.6× |
| D12 | P3 | **Fixed and verified by implementation testing**; Chapter 13–14 map links **deferred with justification** (no authored association) | `v26_m12b_notation_test` | Yes: angle, \|−i⟩ |
| D13 | P3 | **Fixed and verified by implementation testing** (tablets; phones keep the scrollable line) | `v26_m12b_native_layout_test` | Yes: `tab_p_10` |
| D14 | P3 | **Fixed but further device verification required** (5-qubit and landscape) | — (TeX webview) | Yes: 2-qubit phone |
| D15 | P3 | **Deferred with justification** (redesign, out of scope) | — | — |
| D16 | P3 | **Deferred with justification** (new UI, out of scope) | — | — |
| D17 | P3 | **Fixed and verified by implementation testing** | `v26_m12b_back_navigation_test` | Yes: phone |
| D18 | P3 | **Superseded by deliberate feature removal** | covered by the D06 tests | Yes: no M tile |
| iOS | — | **Blocked by environment** (toolchain; app launches with a scratch-only migration) | — | Launch smoke only |

## 19. Remaining limitations
1. **D07: short activities on tablets.** 1–2-qubit lessons still leave about half the screen empty, both landscape and portrait. Needs a product decision; the Home tablet layout is likewise unchanged.
2. **Bloch orbit interaction changed:**
   - **Horizontal:** dragging right now turns the near surface right (it went left in the mirrored drawing).
   - **Vertical:** dragging down raises the camera.
   - **Default view:** the camera values are unchanged, but the picture now shows +X at the front-left instead of +X at the right.

   Learners and the web team will notice the new orientation.
3. **Inline maths in intro dialogs** renders slightly smaller than the surrounding prose.
4. **TalkBack** not run; semantics-tree verification only.
5. **iOS/iPadOS:** no functional pass; project migration pending a decision.
6. **Android 14:** a focused pass only (M45, layout, persistence).
7. **Phones:** a dense 4–5-qubit state is a single horizontally scrollable line with no continuation indicator. It is inspectable by scrolling, but not discoverable.
8. **Widget tests use the square-glyph test font,** so text-fit assertions are structural; real-font fit was checked on device.
9. **D14** not checked at 5 qubits on device; **D12** Chapter 13–14 links need a curriculum decision.
10. **Not covered in M12B:** Journey 69–71 and Chapter 14 completion; Notebook on a native phone; Notebook-to-Bloch navigation; rotation-angle dialogs (outstanding from M12A).

## 20. Recommendations for M12C
- Independently retest **D01, D02 and D03 first** (release blockers), then D05, D06 and D07 on a **real or clean Android 14 tablet**.
- Run a **TalkBack** walkthrough of a lesson, a Mastery challenge and the Journey catalogue.
- Decide on the **D07 short-activity layout** and on the **Bloch default view and orbit direction** (keep or adjust).
- Decide on the **iOS minimum version (15.0)** and the migration, then run iPhone and iPad passes on the release toolchain.
- After any further change, rerun the complete suite once.

## 21. M12C retest checklist

**Release-critical:**

| ID | Original steps (M12A) | Expected now | Device / orientation | Adjacent checks | Implementation risk to probe |
|---|---|---|---|---|---|
| D01 | Mastery → 45 → Start; read CONDITION | Bar over q₄ (q₃ ↦ q₃ ⊕ (q₀·q₂·q̄₄)); TalkBack says "not q 4" | Tablet L+P, phone, web | Fractions and roots unchanged (L67 intro, Notebook); M45 solvable (X q4, MCX q0,q2,q4 → q3, X q4) | Other stretchy constructs now render through the flattened path: look for misplaced accents or arrows anywhere maths appears |
| D02 | L67: drag CX by its centre onto q1, release | Preview and gate on q1 (target); bottom wire reachable anywhere near it | Tablet L+P (Android 14 and 16), phone L+P | X/H on first, middle and last wires; later columns; MCX chooser target; drag-cancel and off-canvas; scrolled long circuit; Notebook example; Mastery; Sandbox 5q | Feedback is centred under the finger (hidden by it): judge by the canvas preview; web narrow layout also changed |
| D03 | Bloch Explorer → H → S | +X front-left, +Y right; H→S path counter-clockwise seen from above; numbers unchanged | Phone P+L, tablet, web | Rx, Ry, Rz π/2 senses; 2π paths; measurement axis and outcome markers; drag the tip (stays under the finger); orbit to extreme pitch; Composer Bloch summary; Notebook Bloch | Orbit drag direction changed deliberately; check that drag-to-state on the far side is impossible and that the rim behaves |
| D06 | Sandbox → M tile | No M tile on native; web still has M | Phone, tablet, web | Upgrade from a 2.6.0 build with a saved measured circuit: notice, Cancel keeps it, Remove keeps gates, restart | Measurement lessons (MeasurementLab) unaffected |
| D05 | Lesson 3: one X → Check | Rejected with the "more than one gate" message; 3 X accepted; 2 X rejected as a state mismatch | Phone, web | Already-completed Lesson 3 stays completed; other lessons unchanged | — |

**Should be retested:**

| ID | Steps | Expected | Device |
|---|---|---|---|
| D04 | J63, J67, M44 Experiment; J61; J64/J66 mystery | Typeset maths, no TeX | Phone and tablet |
| D07 | L1, L67, L68, M45, Sandbox 5q, Notebook example | Larger circuit; panels sized to content; Check visible; portrait stacked with side-by-side states | Tablet L+P, Android 14; phones unchanged |
| D08 | TalkBack: Journey catalogue (locked), L1 goal, L67 fixed gates, a placed CX | "Lesson N, locked"; maths in words; "Fixed gate CY, control q0, target q1, step 2" | Phone |
| D09 | 5q Sandbox, drag a gate, read logcat | No app trace lines | Any Android release |
| D10 | M45 or L68: X(q3)/X(q1) → Check | "The displayed input produces the correct result, but…" | Native and web |
| D11 | 360×640 dp at 1.3× / 1.6×: Home, Mastery header | Count visible; challenge number visible | Small phone |
| D12 | Bloch angle; M2 \|−i⟩; Notebook kets; Learning Map arrows | π/2; \|−i⟩; no split kets; → | Phone |
| D13 | Tablet 5q dense state | Whole-term wrap, Show all, Copy | Tablet |
| D14 | Operator Matrix at 2 and 5 qubits, portrait and landscape | Scrollbar below the last row; all entries reachable | Phone and tablet |
| D17 | Complete a lesson, Back on Discovery; open a new lesson, Back on mystery | Returns to the Journey; no new lesson opened; progress unchanged | Phone and tablet |

**Outstanding verification from M12A (release-critical unless marked optional):**
- Android 14 on a real tablet or a clean image, extending this focused pass;
- TalkBack;
- iOS and iPadOS, after the migration decision;
- Journey 69–71 and Chapter 14 completion, including the chapter-complete dialog and Back on it (D17 change);
- Notebook on a native phone, and Notebook → Bloch;
- rotation-gate angle dialogs; controlled-gate dialogs (3+ qubits); placed-gate movement and duplication on phones;
- performance: cold/warm start, a re-run memory loop with verified steps, frame timing on a 5q tablet circuit (optional extended);
- lifecycle: process death during an MCX dialog; rotation mid-drag (optional extended).

# Qubit Quest v2.7: circuit document and persistence strategy

Status: **design (M1). No code, no schema change, no migration in M1.** The named library is built in M5 and import/export in M6, both from this design.

## 1. What exists [Existing]

| Layer | Content | Storage |
|---|---|---|
| **Schema 1** (`SandboxCircuitSnapshot`, `sandbox_circuit_persistence.dart`) | Grid snapshot, pre-v2.6 | `sandbox_circuit_snapshot`, `sandbox_circuit_snapshot_q{n}`. Read-only legacy source; never written by current code. |
| **Schema 2** (`SandboxProgramSnapshot`) | `schemaVersion: 2`, `qubitCount`, `classicalBitCount`, `initialStateLabel`, `initialState` [[re, im]…], `operations` [{id, column, kind: unitary \| measureZ, gateType, target, control?, secondControl?, controls?, angle?, isDeletable} \| {qubit, classicalBit}] | One slot per qubit count. |

The schema-2 slots are written in this order:

1. The definition is written to a staging key, `sandbox_circuit_v2_stage_q{n}_{id}`, and verified on readback.
2. The pointer `sandbox_circuit_v2_active_q{n}` is set to that staging key.
3. The previous pointer goes to `…_previous_q{n}` for explicit recovery.

Loading follows these rules:

- **Load order:** a pending queue entry, then the active pointer, then the legacy schema-1 keys (migrated in memory, never deleted).
- **Writers:** the web Sandbox session and the native Sandbox share one `CircuitSaveQueue` per qubit count (`SandboxWorkspacePersistence.forStorage`).

Properties worth keeping:

- every write is verified;
- there is one "current" pointer per slot, and recovery is explicit;
- decoding is pure;
- operations carry stable `GateId`s;
- schema-2 additions have been additive (the M7 `controls` list).

What is missing for a library:

- identity and name;
- more than one circuit per qubit count;
- metadata (description, timestamps, provenance);
- a portable envelope for export.

## 2. Proposed model: `CircuitDocument` [Proposed, M5]

```text
CircuitDocument (immutable)
  documentId      String   stable UUID-like id, unique per document (never reused)
  formatVersion   int      document envelope version (starts at 1)
  name            String   user-visible, 1–80 chars
  description     String   optional, ≤ 2,000 chars
  createdAt       DateTime UTC, ISO-8601 in JSON
  modifiedAt      DateTime UTC; changes on every content save
  origin          enum     sandbox | notebookExample | lessonCopy | challengeCopy | imported
  originRef       String?  e.g. Notebook example id / lesson id (provenance, never a live link)
  program         schema-2 payload, unchanged: qubitCount, classicalBitCount,
                  initialStateLabel, initialState, operations (ordered, with ids, columns,
                  parameters, classical destinations)
```

Design rules:

1. **The program is the schema-2 payload, verbatim.** A document wraps a `SandboxProgramSnapshot` encoding and does not redefine it. The circuit decoder, its validation and its resource bounds stay single. A future operation type (for example SWAP in M4) is added to schema 2 additively and appears in documents automatically.
2. **Classical bits and measurements** are already in the payload (`classicalBitCount`, `measureZ` operations). Documents can therefore hold measured circuits on any platform. Native still opens them through the existing `UnexecutedMeasuredCircuit` recovery path (§0 platform strategy).
3. **Two different version numbers:** `formatVersion` is the envelope and `schemaVersion` is the program. A reader rejects any unknown version and never guesses.
4. **Ids:**
   - `documentId` identifies a saved circuit;
   - `GateId`s identify operations within a program and are preserved through save and load (the session's undo/redo and selection rely on this);
   - exported copies keep operation ids, and a new `documentId` is assigned when importing a *copy*.
5. **Fixed operations** (`isDeletable: false`) can exist only in an `origin: lessonCopy/challengeCopy` program, and when copied into a personal document they become deletable. A personal circuit never inherits lesson restrictions (see `V27_CONNECTED_WORKSPACES.md` §3).

## 3. Storage layout [Proposed, M5]

```text
qq_circuit_library_v1_index        JSON list of {documentId, name, qubitCount, modifiedAt, origin}
qq_circuit_doc_v1_{documentId}     one CircuitDocument JSON per key
```

- Writes use the same verified-write discipline as the Sandbox: write, read back, verify, and only then update the index. The index is rebuildable from the documents, so a lost or corrupt index is repaired by a scan and never treated as "no circuits".
- **The Sandbox slots are not the library.** `sandbox_circuit_v2_*` stay the autosave "scratch" circuits per qubit count, unchanged in format, keys and behaviour.
  - "Save to library" **copies** the Sandbox program into a new document.
  - "Open in Sandbox" **copies** a document into the Sandbox slot. This is an explicit, confirmed replacement; the previous Sandbox content goes to the recovery pointer, as every save already does.
  - **Proposed default:** a library document opens in its *own* Composer slot (a "document session"), not in the Sandbox. The Sandbox scratch circuit is then never replaced.

## 4. Migration strategy (backward-compatible)

- **M1: nothing.** No key is read, written, renamed or deleted.
- **M5:**
  - no automatic migration; the library starts empty;
  - existing Sandbox circuits are untouched and stay where they are;
  - "Save to library" is the only way a Sandbox circuit enters the library, and it copies.
- **Downgrade safety:** an older build ignores the `qq_circuit_*` keys, and its Sandbox keeps working, because the Sandbox keys are unchanged.
- **Schema-1 legacy keys:** kept readable. Deleting them is out of scope; they cost nothing, and deleting user data is irreversible.
- **Invariant:** no v2.7 code path may delete or overwrite `sandbox_circuit_snapshot*` or `sandbox_circuit_v2_*` except the existing save queue, which writes only the current definition and keeps the previous one for recovery.

## 5. Import and export compatibility [Proposed, M6]

- **Native format:** `application/json` containing `{ "qubitQuest": "circuit", "formatVersion": 1, "document": CircuitDocument }`.
- **Import:**
  - validate via `SandboxProgramSnapshot.decode` plus `CircuitProgram._validate`, and reject the file on any failure, never repairing it silently;
  - enforce the existing bounds (≤ 5 qubits in the product, ≤ 1,024 classical bits, column ≤ 10,000);
  - the result is always a **new** document (new `documentId`, `origin: imported`) and never overwrites an existing one.
- **Gate set:** export only gates the app can execute. Import rejects unknown `gateType` names; it does not drop them.
- **Interchange (M6 decision):** OpenQASM 2/3 export is feasible for the current gate set (h, x, y, z, s, t, rx, ry, rz, cx, cy, cz, ccx, and mcx via `ctrl @ x` in QASM 3).
  - The qubit index stays the q0 = LSB convention; state it in the file header.
  - Import of QASM needs a parser. That is a dependency decision for M6 and is not assumed here.
- **Sharing an immutable representation (M6/M7):** an export is a value. A share link carries an encoded document (size-bounded) and opens as a copy; it never references a live session.

## 6. Open questions for review

1. Library on native: same storage on Android? (Recommended: yes for storage and the model; UI scope decided in M5 under the platform strategy.)
2. Per-document undo history: never persisted (as in v2.6); confirm.
3. Maximum library size (proposed 200 documents) and behaviour when storage is full.

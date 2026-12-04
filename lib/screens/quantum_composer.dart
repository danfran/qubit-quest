import '../models/sandbox_program_snapshot.dart';
import '../widgets/sandbox_load_recovery.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:quantumquiz/utils/qq_trace.dart';
import 'package:quantumquiz/widgets/circuit_layout_metrics.dart';
import 'package:quantumquiz/models/composer_host_capabilities.dart';
import 'package:quantumquiz/models/composer_check_feedback.dart';
import 'package:quantumquiz/screens/multi_controlled_gate_placement_dialog.dart';
import 'package:quantumquiz/models/circuit_save_queue.dart';
import 'package:quantumquiz/widgets/circuit_save_status.dart';
import 'package:quantumquiz/models/progression_rules.dart';
import 'package:advance_math/advance_math.dart';
import 'package:flutter/material.dart';
import 'package:quantumquiz/models/adaptive_learning.dart';
import 'package:quantumquiz/models/discovery_progress.dart';
import 'package:quantumquiz/models/gate_educational_info.dart';
import 'package:quantumquiz/models/notebook_entries.dart';
import 'package:quantumquiz/models/notebook_entry.dart';
import 'package:quantumquiz/models/logical_gate_footprint.dart';
import 'package:quantumquiz/models/mastery_challenge_catalogue.dart';
import 'package:quantumquiz/models/mastery_2_reinforcement.dart';
import 'package:quantumquiz/models/mastery_2_presentation.dart';
import 'package:quantumquiz/models/placed_quantum_gate.dart';
import 'package:quantumquiz/models/quantum_matrix.dart';
import 'package:quantumquiz/models/quantum_circuit.dart';
import 'package:quantumquiz/models/sandbox_circuit_persistence.dart';
import 'package:quantumquiz/screens/learning_flow_widgets.dart';
import 'package:quantumquiz/screens/operator_matrix_dialog.dart';
import 'package:quantumquiz/screens/rotation_gate_dialog.dart';
import 'package:quantumquiz/screens/gate_replacement_dialog.dart';
import 'package:quantumquiz/screens/gate_inspector_dialog.dart';
import 'package:quantumquiz/screens/three_qubits_gate_target_qubits_selection_dialog.dart';
import 'package:quantumquiz/screens/two_qubits_gate_target_qubit_selection_dialog.dart';
import 'package:quantumquiz/utils/complex_formatter.dart';
import 'package:quantumquiz/utils/quantum_state_formatter.dart';
import 'package:quantumquiz/widgets/adaptive_learning_card.dart';
import 'package:quantumquiz/widgets/circuit_canvas_metrics.dart';
import 'package:quantumquiz/widgets/composer_circuit_canvas.dart';
import 'package:quantumquiz/widgets/composer_gate_palette.dart';
import 'package:quantumquiz/widgets/latex_text.dart';
import 'package:quantumquiz/widgets/mastery_evidence_view.dart';
import 'package:quantumquiz/widgets/level_header_router.dart';
import 'package:quantumquiz/widgets/level_type_headers.dart';
import 'package:quantumquiz/widgets/lesson_content_safe_area.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/widgets/state_vector_display.dart';
import 'package:quantumquiz/models/level_completion_action.dart';
import 'package:quantumquiz/widgets/qubit_quest_dialog.dart';
import 'package:quantumquiz/widgets/qubit_quest_primitives.dart';
import 'package:quantumquiz/widgets/qubit_quest_activity_shell.dart';
import 'package:quantumquiz/models/circuit_editing.dart';
import 'package:quantumquiz/theme/qubit_quest_visuals.dart';
import 'package:quantumquiz/models/composer_gate_capabilities.dart';
import 'package:quantumquiz/models/gate_id.dart';

import '../models/qq_level.dart';

enum _MasteryChallengeCompletionAction {
  review,
  continueJourney,
}

typedef _ComposerInsertCallback = CircuitEditOutcome Function({
  required Gate gate,
  required CircuitLocation location,
  int? controlQubit,
  int? secondControlQubit,
  List<int>? controlQubits,
});

/// Drives the Composer's normal insertion pipeline without exposing its live
/// circuit or its completion/validation internals.
class QuantumComposerController {
  _ComposerInsertCallback? _insert;

  bool get isAttached => _insert != null;

  CircuitEditOutcome insertGate({
    required Gate gate,
    required CircuitLocation location,
    int? controlQubit,
    int? secondControlQubit,
    List<int>? controlQubits,
  }) {
    final insert = _insert;
    if (insert == null) {
      return const CircuitEditOutcome(
        CircuitEditStatus.notFound,
        detail: 'QuantumComposerController is not attached.',
      );
    }
    return insert(
      gate: gate,
      location: location,
      controlQubit: controlQubit,
      secondControlQubit: secondControlQubit,
      controlQubits: controlQubits,
    );
  }

  void _attach(_ComposerInsertCallback insert) => _insert = insert;

  void _detach() => _insert = null;
}

enum ComposerSessionOwnership {
  campaign,
  sandbox,
  temporary,
}

@visibleForTesting
bool requiresRotationAngleSelection(Gate gate) {
  return gate.requiresAngle && gate.angle == null;
}

/// Pins the tablet circuit display scale (v2.6 M12B) for tests written
/// against the 100% circuit geometry; null uses the responsive scale.
@visibleForTesting
double? debugQuantumComposerCircuitScale;

class QuantumComposer extends StatefulWidget {
  final NumericActivityDomain activityDomain;
  final int levelId;
  final ComposerLevel level;
  final Function(int unlockedLevel)? onLevelUnlocked;
  final bool isCompleted;
  final QuantumComposerController? controller;
  final ComposerSessionOwnership sessionOwnership;
  final SandboxCircuitSnapshot? initialSandboxSnapshot;
  final SandboxProgramSnapshot? initialSandboxProgram;
  final SandboxPersistenceStore sandboxPersistenceStore;
  final MasteryChallengeDefinition? masteryChallenge;

  /// What this host offers (v2.6 M12B): the native Composer runs unitary
  /// circuits only, so it does not offer measurement placement.
  final ComposerHostCapabilities capabilities;

  const QuantumComposer({
    super.key,
    required this.levelId,
    this.activityDomain = NumericActivityDomain.journey,
    required this.level,
    required this.onLevelUnlocked,
    this.isCompleted = false,
    this.controller,
    this.sessionOwnership = ComposerSessionOwnership.campaign,
    this.initialSandboxSnapshot,
    this.initialSandboxProgram,
    this.sandboxPersistenceStore = const SandboxPersistenceStore(),
    this.masteryChallenge,
    this.capabilities = ComposerHostCapabilities.nativeComposer,
  });

  @override
  State<QuantumComposer> createState() => _QuantumComposerState();
}

class _QuantumComposerState extends State<QuantumComposer>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  // Qubit Quest composer visual system tokens. Use these exact colours for composer surfaces.
  // Compatibility aliases. QubitQuestColors is the canonical authority.
  static const Color qqBlack = QubitQuestColors.background;
  static const Color qqCard = QubitQuestColors.surface;
  static const Color qqCard2 = QubitQuestColors.surfaceRaised;

  static const Color qqBorder = QubitQuestColors.border;
  static const Color qqBorderSoft = QubitQuestColors.borderSoft;
  static const BorderSide qqComposerCardBorder =
      BorderSide(color: qqBorder, width: 1);
  static const BorderSide qqComposerInnerBorder =
      BorderSide(color: qqBorderSoft, width: 1);

  static const Color qqCyan = QubitQuestColors.accentInteractive;
  static const Color qqPurple = QubitQuestColors.accentStrong;
  static const Color qqGreen = QubitQuestColors.success;
  static const Color qqYellow = QubitQuestColors.warning;

  bool get _isMastery =>
      widget.masteryChallenge != null ||
      (widget.activityDomain == NumericActivityDomain.historicalMastery);

  late int _numQubits;
  late String _taskDescription;
  late List<Complex> _initialState;
  late List<Gate> _availableGates;
  late List<List<Complex>> _solutionVector;
  late QuantumCircuit _circuit;

  SelectedGateType _currentMode = SelectedGateType.none;
  int? _cnotControlQubit;

  int? _ccnotControl1Qubit;
  int? _ccnotControl2Qubit;

  // Hints state
  List<String> _hints = [];
  int _currentHintIndex = -1;

  GateId? _selectedGateId;
  bool _isCircuitDragActive = false;

  String _currentInstructionMessage = "Drag a gate onto the circuit.";
  String? _checkFeedbackTitle;
  String? _checkFeedbackMessage;
  bool _checkFeedbackSuccess = false;
  bool _isShowingCompletionDialog = false;
  bool _levelSolved = false;
  late bool _isCompleted;

  late AnimationController _notebookPulseController;
  late Animation<double> _notebookPulseScale;

  late bool _sharedNonZeroOnly;
  bool _hasUnopenedNotebookEntries = false;
  bool _canReviewMappedNotebookEntry = false;
  late AdaptiveLearningSession _adaptiveLearningSession;
  AdaptiveLearningInsight? _adaptiveInsight;
  bool _adaptiveInsightDismissed = false;
  late final CircuitSaveQueue _sandboxSaves =
      widget.sandboxPersistenceStore.programs.queue(_numQubits);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isCompleted = widget.isCompleted;
    _adaptiveLearningSession = AdaptiveLearningSession(
      level: widget.level,
      notebookEntry: _notebookEntryForLevel(),
    );
    _notebookPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _notebookPulseScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.12), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.12, end: 1.0), weight: 55),
    ]).animate(
      CurvedAnimation(
        parent: _notebookPulseController,
        curve: Curves.easeOutCubic,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadNotebookAttentionState();
      if (runningAsQuantumComposer()) {
        _showComposerIntro();
      } else if (widget.level.conceptIntro != null) {
        _showConceptIntro(widget.level.conceptIntro!);
      }
    });

    _hints = widget.level.hints ?? [];
    _currentHintIndex = -1;

    _circuit = _createInitialCircuit();
    _previouslyMeasured = _circuit.hasMeasurements;
    if (_ownsSandboxWorkspace) _circuit.addListener(_sandboxDefinitionChanged);
    final activeLevel = _circuit.currentLevel;
    _numQubits = activeLevel.numQubits;
    _sharedNonZeroOnly = defaultNonZeroOnlyForQubitCount(_numQubits);
    _taskDescription = activeLevel.taskDescription;
    _initialState = activeLevel.initialQubitsState;
    // v2.6 M10: MCX is placed natively with the shared multi-control
    // chooser (see the drop handler), so Chapter 14 is completable here.
    _availableGates = activeLevel.availableGates;
    _solutionVector = activeLevel.solutionFinalVector;
    widget.controller?._attach(_insertGateFromController);
    if (_ownsSandboxWorkspace) {
      unawaited(_scheduleSandboxPersistence());
    }

    qqTrace(() => 'Task: $_taskDescription');
    qqTrace(() => 'Number of qubits: $_numQubits');
    qqTrace(() => 'Initial state: $_initialState');
    qqTrace(() => 'Available gates: $_availableGates');
    qqTrace(() => 'Solution vector: $_solutionVector');
  }

  @override
  void dispose() {
    if (_ownsSandboxWorkspace) {
      unawaited(_scheduleSandboxPersistence());
    }
    if (_ownsSandboxWorkspace)
      _circuit.removeListener(_sandboxDefinitionChanged);
    WidgetsBinding.instance.removeObserver(this);
    widget.controller?._detach();
    _notebookPulseController.dispose();
    super.dispose();
  }

  bool get _ownsSandboxWorkspace =>
      widget.sessionOwnership == ComposerSessionOwnership.sandbox;

  QuantumCircuit _createInitialCircuit() {
    if (_ownsSandboxWorkspace) {
      final program = widget.initialSandboxProgram;
      if (program != null) {
        final restored = program.restoreCircuit();
        if (!restored.hasMeasurements) restored.runSimulation();
        return restored;
      }
      final legacy = widget.initialSandboxSnapshot;
      if (legacy != null) return legacy.restoreCircuit();
    }
    return QuantumCircuit(currentLevel: widget.level);
  }

  bool _previouslyMeasured = false;
  void _sandboxDefinitionChanged() {
    final becameUnitary = _previouslyMeasured && !_circuit.hasMeasurements;
    _previouslyMeasured = _circuit.hasMeasurements;
    if (becameUnitary) _circuit.runSimulation();
    unawaited(_scheduleSandboxPersistence());
    if (mounted) setState(() {});
  }

  Future<void> _scheduleSandboxPersistence() {
    if (!_ownsSandboxWorkspace) return Future<void>.value();
    return _sandboxSaves.saveProgram(SandboxProgramSnapshot.capture(_circuit));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_ownsSandboxWorkspace &&
        (state == AppLifecycleState.inactive ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.detached)) {
      unawaited(_scheduleSandboxPersistence());
    }
  }

  @override
  void didUpdateWidget(covariant QuantumComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller?._detach();
    widget.controller?._attach(_insertGateFromController);
  }

  CircuitEditOutcome _insertGateFromController({
    required Gate gate,
    required CircuitLocation location,
    int? controlQubit,
    int? secondControlQubit,
    List<int>? controlQubits,
  }) {
    final CircuitEditOutcome outcome;
    if (gate.type == SelectedGateType.mcx) {
      if (controlQubits == null) {
        return const CircuitEditOutcome(
          CircuitEditStatus.invalid,
          detail: 'MCX requires its control list.',
        );
      }
      outcome = _circuit.insertMultiControlledGateWithOutcome(
          gate, location.column, location.qubit, controlQubits);
    } else if (gate.type == SelectedGateType.ccnot) {
      if (controlQubit == null || secondControlQubit == null) {
        return const CircuitEditOutcome(
          CircuitEditStatus.invalid,
          detail: 'CCNOT requires two controls.',
        );
      }
      outcome = _circuit.insertTripleGateWithOutcome(
        gate,
        location.column,
        location.qubit,
        controlQubit,
        secondControlQubit,
      );
    } else if (gate.type == SelectedGateType.cnot ||
        gate.type == SelectedGateType.cz ||
        gate.type == SelectedGateType.cy) {
      if (controlQubit == null) {
        return const CircuitEditOutcome(
          CircuitEditStatus.invalid,
          detail: 'Controlled gate requires a control.',
        );
      }
      outcome = _circuit.insertDoubleGateWithOutcome(
        gate,
        location.column,
        location.qubit,
        controlQubit,
      );
    } else {
      outcome = _circuit.insertSingleGateWithOutcome(
        gate,
        location.column,
        location.qubit,
      );
    }
    _handleCommittedCircuitEdit(outcome);
    return outcome;
  }

  void _setInteractionMode(SelectedGateType mode) {
    setState(() {
      _currentMode = mode;
      _cnotControlQubit = null; // Reset CNOT control on mode change
      _ccnotControl1Qubit = null;
      _ccnotControl2Qubit = null;
      if (mode == SelectedGateType.delete) {
        _currentInstructionMessage = "Tap on a gate to delete it.";
      } else {
        _currentInstructionMessage =
            "Drag a gate onto the circuit."; // Default message for drag mode
      }
    });
    qqTrace(() => 'Interaction mode set to: $_currentMode');
  }

  Future<void> _handleGateDrop(ComposerCircuitDropIntent intent) async {
    final destination = intent.destination;
    final droppedGate = intent.data.gate;
    final droppedGateType = droppedGate.type;
    CircuitEditOutcome editOutcome = CircuitEditOutcome.same;
    final tappedQubitLine = destination.location.qubit;
    final insertionPosition = destination.location.column;

    qqTrace(() => 
        'Dropped on Qubit line: $tappedQubitLine at insertion position: $insertionPosition');

    if (intent.data.isPlaced) {
      final sourceId = intent.data.sourceId!;
      final plan = intent.movePlan ??
          _circuit.planLogicalGateMove(
            sourceId,
            CircuitLocation(
              qubit: tappedQubitLine,
              column: insertionPosition,
            ),
          );
      final result = _circuit.commitLogicalGateMovePlan(plan);
      _handleCommittedCircuitEdit(result, selectionAfter: sourceId);
      return;
    }

    if (droppedGateType == SelectedGateType.cnot ||
        droppedGateType == SelectedGateType.cz ||
        droppedGateType == SelectedGateType.cy) {
      // For CNOT/CZ drag and drop, we need to select control/target after dropping.
      // This is a more complex interaction. For simplicity in this initial drag/drop,
      // let's assume CNOT/CZ drag requires dropping the control part, and then
      // a subsequent tap selects the target. Or, the drop position implies control,
      // and the nearest other qubit line is the target? This needs careful UI design.

      // A simpler approach for initial drag/drop: CNOT/CZ drag places a CNOT/CZ
      // with control on the dropped line and target on the next line (if available).
      // This might not be ideal but simplifies the initial implementation.
      // A better approach might involve a special CNOT/CZ drag feedback that shows
      // both control and target and lets the user position both before dropping.

      // Let's go with the simpler approach for now: Drop implies control qubit.
      // Target is the next available qubit line, if different from control.
      int? controlQubitLine;
      Gate droppedGate = Gate.fromIdentifier(droppedGateType);
      String gateLabel = droppedGate.label;

      if (_numQubits == 1) {
        qqTrace(() => 
            'Cannot place $gateLabel on single qubit or invalid target.');
        // Optionally provide feedback
        return;
      } else if (_numQubits == 2) {
        if (tappedQubitLine == 0) {
          controlQubitLine = 1;
        } else if (tappedQubitLine == 1) {
          controlQubitLine = 0;
        }
      } else if (_numQubits > 2) {
        await _showCNOTTargetSelectionDialog(
            context, tappedQubitLine, _numQubits);
        if (_cnotControlQubit != null) {
          controlQubitLine = _cnotControlQubit;
        }
      }

      if (controlQubitLine != null && tappedQubitLine != controlQubitLine) {
        qqTrace(() => 
            '$gateLabel placement (control line = $_cnotControlQubit and target line = $tappedQubitLine).');
        editOutcome = _circuit.insertDoubleGateWithOutcome(
            droppedGate, insertionPosition, tappedQubitLine, controlQubitLine);
        qqTrace(() => 
            "Gate $gateLabel inserted at position $insertionPosition on qubits $tappedQubitLine and $controlQubitLine.");
      } else {
        qqTrace(() => 
            'Invalid $gateLabel placement (control == target or not enough qubits).');
        // Optionally provide feedback
        return;
      }
    } else if (droppedGateType == SelectedGateType.mcx) {
      // v2.6 M10: the shared chooser (same as the web Composer).
      final reason = multiControlledUnavailableReason(_numQubits);
      if (reason != null) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(reason)));
        return;
      }
      final controls = await showMultiControlledPlacementDialog(context,
          targetQubit: tappedQubitLine, numQubits: _numQubits);
      if (!mounted || controls == null) return;
      editOutcome = _circuit.insertMultiControlledGateWithOutcome(
          Gate.fromIdentifier(SelectedGateType.mcx),
          insertionPosition,
          tappedQubitLine,
          controls);
    } else if (droppedGateType == SelectedGateType.ccnot) {
      if (_numQubits < 3) {
        qqTrace(() => 
            'Cannot place CCNOT on less than 3 qubits circuit or invalid target.');
        // Optionally provide feedback
        return;
      } else if (_numQubits >= 3) {
        await _showCCNOTTargetSelectionDialog(
            context, tappedQubitLine, _numQubits);
      }

      if (_ccnotControl1Qubit != null &&
          _ccnotControl2Qubit != null &&
          tappedQubitLine != _ccnotControl1Qubit &&
          tappedQubitLine != _ccnotControl2Qubit) {
        qqTrace(() => 
            'CCNOT placement (control line 1 = $_ccnotControl1Qubit, control line 2 = $_ccnotControl2Qubit and target line = $tappedQubitLine).');
        editOutcome = _circuit.insertTripleGateWithOutcome(
            droppedGate,
            insertionPosition,
            tappedQubitLine,
            _ccnotControl1Qubit!,
            _ccnotControl2Qubit!);
        qqTrace(() => 
            "Gate CCNOT inserted at position $insertionPosition on qubits $tappedQubitLine, $_ccnotControl1Qubit and $_ccnotControl2Qubit.");
      } else {
        qqTrace(() => 
            'Invalid CCNOT placement (control == target or not enough qubits).');
        // Optionally provide feedback
        return;
      }
    } else if (requiresRotationAngleSelection(droppedGate)) {
      final selectedAngle = await _showRotationAngleSetDialog(
        context,
        gateType: droppedGateType,
      );
      if (selectedAngle == null) {
        qqTrace(() => 
            'Rotation angle selection cancelled for $droppedGateType. Gate not inserted.');
        return;
      } else {
        Gate updatedRotationGate =
            Gate.fromIdentifier(droppedGateType, angle: selectedAngle);
        editOutcome = _circuit.insertSingleGateWithOutcome(
            updatedRotationGate, insertionPosition, tappedQubitLine);
      }
      qqTrace(() => 
          "Gate inserted at position $insertionPosition on qubit $tappedQubitLine.");
    } else if (droppedGateType != SelectedGateType.draggedGate) {
      editOutcome = _circuit.insertSingleGateWithOutcome(
          droppedGate, insertionPosition, tappedQubitLine);
      qqTrace(() => 
          "Gate inserted at position $insertionPosition on qubit $tappedQubitLine.");
    }

    _handleCommittedCircuitEdit(editOutcome);
  }

  Future<void> _showCNOTTargetSelectionDialog(
      BuildContext context, int targetQubit, int numQubits) async {
    // Ensure dialog is not already shown
    if (ModalRoute.of(context)?.isCurrent != true ||
        Navigator.of(context).canPop() == false) {
      // This is a crude check to avoid showing multiple dialogs.
      // A more robust solution might involve a global boolean or state for dialog visibility.
      return;
    }

    final Map<String, dynamic>? selectedQubit =
        await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (BuildContext dialogContext) {
        return TwoQubitsGateTargetQubitSelectionDialog(
          targetQubitIndex: targetQubit,
          numQubits: numQubits,
        );
      },
    );

    _cnotControlQubit = selectedQubit?['control1'];
  }

  Future<double?> _showRotationAngleSetDialog(
    BuildContext context, {
    SelectedGateType? gateType,
    double? initialAngle,
  }) async {
    // Ensure dialog is not already shown
    if (ModalRoute.of(context)?.isCurrent != true) {
      // This is a crude check to avoid showing multiple dialogs.
      // A more robust solution might involve a global boolean or state for dialog visibility.
      return null;
    }

    final Map<String, dynamic>? selectedAngle =
        await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (BuildContext dialogContext) {
        return RotationGateDialog(
          gateType: gateType,
          initialAngle: initialAngle,
        );
      },
    );
    return selectedAngle?['angle1'] as double?;
  }

  Future<void> _editSelectedRotationAngle() async {
    final selectedId = _selectedGateId;
    if (selectedId == null) return;
    final footprint = _circuit.logicalGateById(selectedId);
    if (footprint == null || !footprint.isParameterEditable) return;
    if (footprint.gate.angle == null) {
      assert(() {
        qqTrace(() => 
          'Selected ${footprint.type} gate ${footprint.id} has no angle; '
          'opening the picker so it can be repaired.',
        );
        return true;
      }());
    }

    final selectedAngle = await _showRotationAngleSetDialog(
      context,
      gateType: footprint.type,
      initialAngle: footprint.gate.angle,
    );
    if (!mounted || selectedAngle == null) return;
    final outcome = _circuit.updateGateParametersWithOutcome(
      selectedId,
      angle: selectedAngle,
    );
    _handleCommittedCircuitEdit(outcome, selectionAfter: selectedId);
    if (outcome.status == CircuitEditStatus.invalid && mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Choose a valid rotation angle.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _replaceSelectedGate() async {
    final selectedId = _selectedGateId;
    if (selectedId == null) return;
    final footprint = _circuit.logicalGateById(selectedId);
    if (footprint == null || !footprint.isEditable) return;

    final candidates = _circuit.availableSingleQubitReplacementTypes
        .where((type) => type != footprint.type)
        .toList(growable: false);
    if (candidates.isEmpty) return;
    final replacementType = await showDialog<SelectedGateType>(
      context: context,
      builder: (dialogContext) => GateReplacementDialog(
        gateTypes: candidates,
      ),
    );
    if (!mounted || replacementType == null) return;

    double? angle;
    final unconfiguredReplacement = Gate.fromIdentifier(replacementType);
    if (unconfiguredReplacement.requiresAngle) {
      angle = await _showRotationAngleSetDialog(
        context,
        gateType: replacementType,
      );
      if (!mounted || angle == null) return;
    }

    final outcome = _circuit.replaceSingleGateWithOutcome(
      selectedId,
      Gate.fromIdentifier(replacementType, angle: angle),
    );
    _handleCommittedCircuitEdit(outcome, selectionAfter: selectedId);
    if (outcome.status == CircuitEditStatus.invalid && mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('That gate cannot replace the selected gate.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _duplicateSelectedGate() {
    final selectedId = _selectedGateId;
    if (selectedId == null) return;
    final outcome = _circuit.duplicateLogicalGateWithOutcome(selectedId);
    _handleCommittedCircuitEdit(
      outcome,
      selectionAfter: outcome.changed ? outcome.affectedGateId : selectedId,
    );
  }

  Future<void> _showCCNOTTargetSelectionDialog(
      BuildContext context, int targetQubit, int numQubits) async {
    // Ensure dialog is not already shown
    if (ModalRoute.of(context)?.isCurrent != true ||
        Navigator.of(context).canPop() == false) {
      // This is a crude check to avoid showing multiple dialogs.
      // A more robust solution might involve a global boolean or state for dialog visibility.
      return;
    }

    final Map<String, dynamic>? selectedQubits =
        await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (BuildContext dialogContext) {
        return ThreeQubitsGateTargetQubitsSelectionDialog(
          targetQubitIndex: targetQubit,
          numQubits: numQubits,
        );
      },
    );

    _ccnotControl1Qubit = selectedQubits?['control1'];
    _ccnotControl2Qubit = selectedQubits?['control2'];
  }

  void _handleCircuitTap(PlacedGateRef? hit) {
    qqTrace(() => 'Tap detected.');

    if (_currentMode == SelectedGateType.delete) {
      qqTrace(() => 'In delete mode.');
      final outcome = hit == null
          ? CircuitEditOutcome.notFound
          : _circuit.removeLogicalGateByIdWithOutcome(hit.id);
      final gateRemoved = outcome.changed;

      if (gateRemoved) {
        _handleCommittedCircuitEdit(outcome, clearSelection: true);
        setState(() {
          _currentMode =
              SelectedGateType.none; // Reset mode after successful deletion
          _currentInstructionMessage = "Gate deleted."; // Reset message
        });
      } else {
        qqTrace(() => 'Gate not deleted.');
        setState(() {
          _currentInstructionMessage = "Gate not deleted."; // Reset message
        });
        // Optional: Provide feedback or reset mode if user taps outside gates
        // setState(() { simulationResult = "No gate tapped. Exiting delete mode."; }); // Example feedback
        // _setInteractionMode(SelectedGateType.none); // Example: Exit delete mode on tap outside
      }
      return; // Exit _handleCircuitTap if in delete mode
    }

    setState(() {
      _selectedGateId = hit?.id;
      _currentInstructionMessage = hit == null
          ? 'Drag a gate onto the circuit.'
          : hit.isMovable
              ? 'Selected gate. Drag to move.'
              : 'Selected gate is fixed.';
    });
  }

  void _validateSelection() {
    final selected = _selectedGateId;
    if (selected != null && !_circuit.containsGate(selected)) {
      _selectedGateId = null;
    }
  }

  void _handleCommittedCircuitEdit(
    CircuitEditOutcome outcome, {
    GateId? selectionAfter,
    bool clearSelection = false,
  }) {
    if (!outcome.changed) {
      if (mounted) setState(_validateSelection);
      return;
    }
    if (clearSelection) {
      _selectedGateId = null;
    } else if (selectionAfter != null) {
      _selectedGateId = selectionAfter;
    }
    _runSimulation();
    if (_ownsSandboxWorkspace) {
      unawaited(_scheduleSandboxPersistence());
    }
    if (mounted) setState(_validateSelection);
  }

  void _handlePlacedGateDeleteRequested(PlacedGateRef source) {
    final result = _circuit.removeLogicalGateByIdWithOutcome(source.id);
    _handleCommittedCircuitEdit(result, clearSelection: true);
  }

  void _runSimulation({bool manualCheck = false}) {
    qqTrace(() => "Running simulation...");

    // ** Call the void simulation method on the circuit **
    // This method executes the simulation and updates circuit.currentState internally.
    qqTrace(() => _circuit.toString());
    if (_circuit.hasMeasurements) return;
    _circuit.runSimulation();
    final simulationError = _circuit.lastSimulationError;
    if (simulationError != null) {
      if (manualCheck && !runningAsQuantumComposer()) {
        _showInvalidCircuitMessage(simulationError.userMessage);
      }
      debugPrint("Simulation blocked by malformed circuit.");
      return;
    }

    // ** Access the updated circuit.currentState property to get the final state **
    // Now that runSimulation is complete, circuit.currentState holds the result.

    // ** Calculate measurement probabilities from the final state **
    // measurementProbabilities = finalState.state.map((amplitude) {
    //   return amplitude.abs() * amplitude.abs();
    // }).cast<double>().toList();
    //
    // debugPrint("Calculated probabilities: $measurementProbabilities");

    if (!runningAsQuantumComposer() && manualCheck) {
      // Format the final state vector for display
      // Access the state data via the finalState object obtained from circuit.currentState
      // simulationResult = "Final State Vector:\n${_circuit.initialState}"; // Assuming formatStateVector helper
      _checkLevelCompletion(manual: manualCheck);
    } else if (!manualCheck && (_checkFeedbackTitle != null || _levelSolved)) {
      setState(() {
        _levelSolved = false;
        _checkFeedbackTitle = null;
        _checkFeedbackMessage = null;
        _checkFeedbackSuccess = false;
      });
    }
    qqTrace(() => "Simulation finished.");
  }

  void _showInvalidCircuitMessage(String message) {
    _setCheckFeedback(
      success: false,
      title: 'Circuit incomplete',
      message: message,
    );
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _handleCheckResultPressed() {
    _runSimulation(manualCheck: true);
  }

  /// The one Check Result action and its enabled state, shared by the
  /// Check Result button and the compact-height Check beside the pinned
  /// palette (v2.6 M12F, M12E-O01): same handler, same lifecycle.
  VoidCallback? get _checkResultAction =>
      _isShowingCompletionDialog ? null : _handleCheckResultPressed;

  void _setCheckFeedback({
    required bool success,
    required String title,
    required String message,
    AdaptiveLearningInsight? adaptiveInsight,
  }) {
    if (!mounted) return;
    setState(() {
      _checkFeedbackSuccess = success;
      _checkFeedbackTitle = title;
      _checkFeedbackMessage = message;
      _adaptiveInsight = adaptiveInsight;
      _adaptiveInsightDismissed = false;
    });
    _revealCheckFeedbackIfScrolled();
  }

  /// In the compact-height layout (v2.6 M12D.1) Check Result sits at the
  /// end of a scrolling page, so new feedback below it can start out of
  /// view. Once it is laid out, scroll the page so the feedback starts at
  /// the top of the viewport and reads downward (v2.6 M12F, M12E-O01): a
  /// check made from the pinned palette shows its explanation at once, and
  /// feedback taller than the short viewport is never revealed from its
  /// end. Ordinary page scrolling is unchanged.
  void _revealCheckFeedbackIfScrolled() {
    if (!_compactHeightLayout) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final feedbackContext = _checkFeedbackAreaKey.currentContext ??
          _portraitCheckAreaKey.currentContext;
      if (!mounted || feedbackContext == null) return;
      Scrollable.ensureVisible(
        feedbackContext,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _dismissAdaptiveInsight() {
    if (!mounted) return;
    setState(() {
      _adaptiveInsightDismissed = true;
    });
  }

  Future<void> _checkLevelCompletion({bool manual = false}) async {
    if (_isShowingCompletionDialog) return;

    // Only check if not already completed to avoid re-triggering
    final result = widget.level.evaluateCircuit(_circuit);
    bool match = result.success;
    if (match) {
      final discoveryTitle = widget.level.discoveryTitle?.trim();
      final unlocksNotebookEntry = discoveryTitle != null &&
          notebookEntriesByDiscoveryTitle.containsKey(discoveryTitle);
      final String keyInsight = _completionKeyInsight();

      setState(() {
        _levelSolved = true;
        _checkFeedbackTitle = _isMastery ? 'Challenge Complete' : null;
        _checkFeedbackMessage = _isMastery ? keyInsight : null;
        _checkFeedbackSuccess = _isMastery;
        _adaptiveInsight = null;
        _adaptiveInsightDismissed = false;
        _isCompleted = _isMastery ? true : _isCompleted;
      });
      if (unlocksNotebookEntry) {
        _playNotebookUnlockPulse();
      }

      _isShowingCompletionDialog = true;
      try {
        await Future.delayed(const Duration(milliseconds: 420));
        if (!mounted) return;

        widget.onLevelUnlocked?.call(widget.levelId + 1);

        if (_isMastery) {
          final action = await _showMasteryChallengeCompletionDialog(
            keyInsight: keyInsight,
          );
          if (!mounted) return;
          if (action == _MasteryChallengeCompletionAction.continueJourney) {
            Navigator.of(context).pop(LevelCompletionAction.nextLevel);
          }
          return;
        }

        if (!mounted) return;
        Navigator.of(context).pop(LevelCompletionAction.nextLevel);
      } finally {
        _isShowingCompletionDialog = false;
      }
    } else {
      _levelSolved = false;
      if (manual) {
        final adaptiveInsight = _adaptiveLearningSession.recordComposerAttempt(
          signature: _adaptiveCircuitSignature(),
          gateCounts: _adaptiveGateCounts(),
          correct: false,
        );
        // The shared explanation (v2.6 M12B): names the exact-state,
        // global-phase, every-input (M12A-D10) or explicit-constraint
        // (M12A-D05) reason instead of a generic retry message.
        _setCheckFeedback(
          success: false,
          title: 'Not yet',
          message: composerCheckFailureMessage(widget.level, result)
              .replaceFirst(RegExp(r'^Not quite yet[.:]\s*'), ''),
          adaptiveInsight: adaptiveInsight,
        );
      } else if (_checkFeedbackSuccess) {
        setState(() {
          _checkFeedbackTitle = null;
          _checkFeedbackMessage = null;
          _checkFeedbackSuccess = false;
          _adaptiveInsight = null;
          _adaptiveInsightDismissed = false;
        });
      }
    }
  }

  String _completionKeyInsight() {
    final explanation = widget.level.solutionExplanation?.trim();
    if (explanation == null || explanation.isEmpty) {
      return 'You solved this challenge.';
    }

    final firstSentenceMatch = RegExp(r'^(.+?[.!?])(?:\s|$)')
        .firstMatch(explanation.replaceAll(RegExp(r'\s+'), ' '));
    final candidate = firstSentenceMatch?.group(1) ?? explanation;
    if (candidate.length <= 180) return candidate;
    return '${candidate.substring(0, 177).trimRight()}...';
  }

  Future<_MasteryChallengeCompletionAction>
      _showMasteryChallengeCompletionDialog({
    required String keyInsight,
  }) async {
    final action = await showDialog<_MasteryChallengeCompletionAction>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return QubitQuestDialog(
          title: 'Challenge Complete',
          maxWidth: 560,
          actions: [
            QubitQuestDialogButton.secondary(
              label: 'Review Challenge',
              onPressed: () => Navigator.of(context)
                  .pop(_MasteryChallengeCompletionAction.review),
            ),
            QubitQuestDialogButton.primary(
              label: 'Continue',
              onPressed: () => Navigator.of(context)
                  .pop(_MasteryChallengeCompletionAction.continueJourney),
            ),
          ],
          child: _MasteryChallengeCompletionBody(
            challengeTitle: _goalTitle(),
            keyInsight: keyInsight,
            solutionExplanation: widget.level.solutionExplanation,
          ),
        );
      },
    );

    return action ?? _MasteryChallengeCompletionAction.review;
  }

  void _playNotebookUnlockPulse() {
    if (!mounted) return;
    _notebookPulseController
      ..stop()
      ..reset()
      ..forward();
  }

  Future<void> _loadNotebookAttentionState() async {
    final mappedEntry = _notebookEntryForLevel();
    final unlocked = await DiscoveryProgress.loadUnlocked();
    final hasUnopened = await DiscoveryProgress.hasUnopenedNotebookEntries(
      notebookEntriesByDiscoveryTitle.keys,
    );
    if (!mounted) return;
    setState(() {
      _hasUnopenedNotebookEntries = hasUnopened;
      _canReviewMappedNotebookEntry =
          mappedEntry != null && unlocked.contains(mappedEntry.discoveryTitle);
    });
    if (hasUnopened) {
      _playNotebookUnlockPulse();
    }
  }

  NotebookEntry? _notebookEntryForLevel() {
    final mastery = widget.masteryChallenge;
    if (mastery != null) {
      return mastery2ReinforcementNotebookEntry(mastery.semanticId);
    }
    final discoveryTitle = widget.level.discoveryTitle?.trim();
    if (discoveryTitle == null || discoveryTitle.isEmpty) return null;
    return notebookEntriesByDiscoveryTitle[discoveryTitle];
  }

  String _adaptiveCircuitSignature() {
    final maxDepth = _circuit.placedGates.fold<int>(
      0,
      (depth, line) => line.length > depth ? line.length : depth,
    );
    if (maxDepth == 0) return 'empty';

    final columns = <String>[];
    for (int column = 0; column < maxDepth; column++) {
      final gates = <String>[];
      for (int qubit = 0; qubit < _circuit.placedGates.length; qubit++) {
        if (column >= _circuit.placedGates[qubit].length) continue;
        final gate = _circuit.placedGates[qubit][column];
        if (gate.gate.type == SelectedGateType.none) continue;
        gates.add(_adaptiveGateSignature(qubit, gate));
      }
      if (gates.isNotEmpty) columns.add(gates.join('+'));
    }
    return columns.isEmpty ? 'empty' : columns.join('|');
  }

  String _adaptiveGateSignature(int qubit, PlacedQuantumGate gate) {
    final role = gate.isControl
        ? 'control'
        : gate.isControl2
            ? 'control2'
            : gate.isTarget
                ? 'target'
                : gate.isLink
                    ? 'link'
                    : 'single';
    final control =
        gate.controlQubitIndex == null ? '' : ':c${gate.controlQubitIndex}';
    final target =
        gate.targetQubitIndex == null ? '' : ':t${gate.targetQubitIndex}';
    return 'q$qubit:${gate.gate.type.name}:$role$control$target';
  }

  Map<SelectedGateType, int> _adaptiveGateCounts() {
    final counts = <SelectedGateType, int>{};
    for (final line in _circuit.placedGates) {
      for (final placedGate in line) {
        final type = placedGate.gate.type;
        if (type == SelectedGateType.none) continue;
        if (placedGate.isLink) continue;
        counts[type] = (counts[type] ?? 0) + 1;
      }
    }
    return counts;
  }

  void _showConceptIntro(String intro) {
    showDialog(
      context: context,
      builder: (ctx) => QubitQuestDialog(
        title: 'Before You Start',
        actions: [
          QubitQuestDialogButton.primary(
            label: 'Got it',
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
        // Math-aware (v2.6 M12B, M12A-D04): intros such as J63, J67 and
        // M44 contain \( … \) formulas that plain Text printed as TeX.
        child: MathAwareText(intro, style: _dialogBodyStyle),
      ),
    );
  }

  static const _dialogBodyStyle = TextStyle(
    color: Color(0xFFD6E3F8),
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w600,
  );

  void _showNextHint() {
    final nextIndex = _currentHintIndex + 1;
    if (nextIndex >= _hints.length) return;
    setState(() => _currentHintIndex = nextIndex);
    showDialog(
      context: context,
      builder: (ctx) => QubitQuestDialog(
        title: 'Hint ${nextIndex + 1} / ${_hints.length}',
        actions: [
          QubitQuestDialogButton.primary(
            label: 'OK',
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: QubitQuestDialog.innerColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: QubitQuestDialog.borderSoftColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: MathAwareText(_hints[nextIndex], style: _dialogBodyStyle),
          ),
        ),
      ),
    );
  }

  void _clearCircuit() {
    final outcome = _circuit.clearPlacedGatesWithOutcome();
    if (!outcome.changed) {
      _handleCommittedCircuitEdit(outcome, clearSelection: true);
      return;
    }
    qqTrace(() => 'Circuit cleared.');
    _setInteractionMode(SelectedGateType.none); // Reset mode
    _cnotControlQubit = null;
    _ccnotControl1Qubit = null;
    _ccnotControl2Qubit = null;
    _levelSolved = false;
    _checkFeedbackTitle = null;
    _checkFeedbackMessage = null;
    _adaptiveInsight = null;
    _adaptiveInsightDismissed = false;
    _handleCommittedCircuitEdit(outcome, clearSelection: true);
  }

  Future<void> _openQuantumNotebook() async {
    _adaptiveLearningSession.recordNotebookOpened();
    final entry = _notebookEntryForLevel();
    final unlocked = await DiscoveryProgress.loadUnlocked();
    if (!mounted) return;

    setState(() {
      _hasUnopenedNotebookEntries = false;
    });

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) {
          if (entry != null && unlocked.contains(entry.discoveryTitle)) {
            return NotebookEntryScreen(entry: entry);
          }
          return const DiscoveriesScreen();
        },
      ),
    );
  }

  void _openGateNotebook(NotebookEntry entry) {
    _adaptiveLearningSession.recordNotebookOpened();
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => NotebookEntryScreen(entry: entry),
      ),
    );
  }

  void _openInspectorRelatedConcept(String discoveryTitle) {
    final entry = notebookEntriesByDiscoveryTitle[discoveryTitle];
    if (entry != null) _openGateNotebook(entry);
  }

  Future<void> _inspectSelectedGate() async {
    final selected = _selectedGateId;
    if (selected == null) return;
    final footprint = _circuit.logicalGateById(selected);
    if (footprint == null) {
      if (mounted) setState(_validateSelection);
      return;
    }
    await _showGateInspector(footprint.gate, footprint: footprint);
  }

  Future<void> _inspectPaletteGate(Gate gate) => _showGateInspector(gate);

  Future<void> _showGateInspector(
    Gate gate, {
    LogicalGateFootprint? footprint,
  }) async {
    final info = GateEducationalCatalog.forType(gate.type);
    final notebookTitle = info?.notebookDiscoveryTitle;
    final notebook = notebookTitle == null
        ? null
        : notebookEntriesByDiscoveryTitle[notebookTitle];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final onOpenNotebook =
            notebook == null ? null : () => _openGateNotebook(notebook);
        if (footprint != null) {
          return GateInspectorDialog(
            footprint: footprint,
            info: info,
            onOpenNotebook: onOpenNotebook,
            onOpenRelatedConcept: _openInspectorRelatedConcept,
          );
        }
        return GateInspectorDialog.forGate(
          gate: gate,
          info: info,
          onOpenNotebook: onOpenNotebook,
          onOpenRelatedConcept: _openInspectorRelatedConcept,
        );
      },
    );
  }

  void _selectComposerMenuAction(String action) {
    switch (action) {
      case 'matrix':
        _showOperatorMatrixDialog();
        break;
      case 'notebook':
        _openQuantumNotebook();
        break;
      case 'clear':
        _clearCircuit();
        break;
      case 'hint':
        _showNextHint();
        break;
    }
  }

  /// Formatted entries of [matrix], `[row][column]` (v2.6 M12D: the
  /// operator matrix dialog lays them out natively, M12C-N02).
  List<List<String>> _formatMatrixEntries(QuantumMatrix matrix) => [
        for (final row in matrix.rows)
          [for (final Complex value in row) formatComplex(value)],
      ];

  void _showOperatorMatrixDialog() {
    if (_circuit.hasMeasurements) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Measurements cannot be represented by a unitary matrix.')));
      return;
    }
    final entries = _formatMatrixEntries(_circuit.getOverallCircuitMatrix());

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return OperatorMatrixDialog(numQubits: _numQubits, entries: entries);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool compactAppBar = MediaQuery.sizeOf(context).width < 900;

    final reviewedMastery = _isMastery &&
        (widget.masteryChallenge?.displayOrder ??
                LevelHeaderRouter.masteryChallengeNumber(widget.levelId)) <=
            20;
    final header = LevelHeaderRouter.headerFor(
      level: widget.level,
      levelId: widget.levelId,
      activityDomain: widget.activityDomain,
      compact: compactAppBar,
      title: runningAsQuantumComposer()
          ? 'Composer'
          : widget.masteryChallenge == null
              ? LevelHeaderRouter.displayLabel(widget.levelId,
                  activityDomain: widget.activityDomain)
              : null,
      subtitle: runningAsQuantumComposer() ? '' : _goalTitle(),
      isCompleted: _isCompleted,
      masteryDisplayOrder: widget.masteryChallenge?.displayOrder,
      actions: _buildAppBarActions(reviewedMastery ? true : compactAppBar),
    );
    final body = LayoutBuilder(builder: (context, constraints) {
      final bool compact = constraints.maxWidth < 720;
      final bool short = constraints.maxHeight < 560;
      // v2.6 M12B (M12A-D07): tablets get a larger circuit and a stacked
      // portrait layout; phones keep their geometry.
      final bool tablet = !compact && !short;
      final bool tabletPortrait =
          tablet && constraints.maxHeight > constraints.maxWidth * 1.15;
      final double circuitScale =
          tablet ? _tabletCircuitScale(constraints.maxHeight) : 1.0;
      _tabletLayout = tablet;
      final Widget circuitCard = _buildCircuitCard(
        compact: short,
        showHeader: false,
        scale: circuitScale,
      );
      final double contentTopPadding = short ? 3 : 5;
      final double contentBottomPadding = short ? 6 : (compact ? 8 : 10);
      final double contentHeight = math.max(
        0,
        constraints.maxHeight - contentTopPadding - contentBottomPadding,
      );
      // v2.6 M12D.1 (M12D-N12): a short, wide viewport uses the stacked
      // layout when the two-column landscape layout cannot hold the
      // activity: the circuit would not get its natural drawing height,
      // or the result column (state panels and Check) would be narrower
      // or shorter than its text-scaled minimum. The page scrolls; the
      // gate palette stays pinned beneath it so every wire scrolled into
      // view can still receive a drop.
      final textScaler = MediaQuery.textScalerOf(context);
      final double resultColumnWidth =
          (constraints.maxWidth - 32 - 6) * _landscapeResultColumnShare;
      final bool compactHeight = short &&
          constraints.maxWidth > constraints.maxHeight &&
          (compact ||
              resultColumnWidth <
                  textScaler.scale(_landscapeResultColumnMinExtent) ||
              contentHeight <
                  textScaler.scale(_landscapeResultColumnMinExtent) ||
              _landscapeCircuitBudget(
                    availableHeight: contentHeight,
                    short: short,
                  ) <
                  _naturalCircuitCardHeight(compact: short));
      _compactHeightLayout = compactHeight;
      final Widget statePanel = _buildPortraitStateSection(
        short: short,
        sideBySide: tabletPortrait,
        // Long (e.g. 32-row) states scroll inside their panels so Check
        // Result stays on screen.
        sideBySideMaxHeight: contentHeight * .3,
      );

      return Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? 12 : 16,
          contentTopPadding,
          compact ? 12 : 16,
          contentBottomPadding,
        ),
        child: compactHeight
            ? _buildCompactHeightComposerLayout(
                circuitCard: circuitCard,
                statePanel: statePanel,
                short: short,
                availableHeight: contentHeight,
              )
            : compact || tabletPortrait
            ? SingleChildScrollView(
                key: const ValueKey('portrait-composer-page-scroll'),
                child: _buildPortraitComposerLayout(
                  circuitCard: circuitCard,
                  statePanel: statePanel,
                  short: short,
                  availableHeight: contentHeight,
                  circuitScale: circuitScale,
                  densePalette: !tabletPortrait,
                ),
              )
            : Center(
                // Very wide displays: keep the activity together.
                child: ConstrainedBox(
                  key: const ValueKey('composer-content-width-cap'),
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: SizedBox(
                    height: contentHeight,
                    child: _buildLandscapeComposerLayout(
                      circuitCardFor: (scale) => _buildCircuitCard(
                        compact: short,
                        showHeader: false,
                        scale: scale,
                      ),
                      short: short,
                      availableHeight: contentHeight,
                      circuitScale: circuitScale,
                    ),
                  ),
                ),
              ),
      );
    });
    if (reviewedMastery) {
      return QubitQuestActivityShell(
        header: header,
        body: body,
      );
    }
    return Scaffold(
      backgroundColor: qqBlack,
      appBar: header,
      body: LessonContentSafeArea(
          child: Column(children: [
        if (_ownsSandboxWorkspace)
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: CircuitSaveStatusView(queue: _sandboxSaves)),
        Expanded(child: body),
      ])),
    );
  }

  Widget _buildPortraitGoalSection({
    required bool short,
    bool uncapped = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildGoalBanner(compact: true, uncapped: uncapped),
      ],
    );
  }

  /// Compact-height layout (v2.6 M12D.1, M12D-N12): the stacked portrait
  /// layout in one vertically scrolling page, with the gate palette pinned
  /// below it. The circuit keeps its natural height, the task is shown
  /// whole, and a wire scrolled into view is always next to the palette.
  Widget _buildCompactHeightComposerLayout({
    required Widget circuitCard,
    required Widget statePanel,
    required bool short,
    required double availableHeight,
  }) {
    return Column(
      key: const ValueKey('compact-height-composer-layout'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            key: const ValueKey('compact-height-composer-page-scroll'),
            child: _buildPortraitComposerLayout(
              circuitCard: circuitCard,
              statePanel: statePanel,
              short: short,
              availableHeight: availableHeight,
              includePalette: false,
              uncappedGoal: true,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: KeyedSubtree(
                key: const ValueKey('compact-height-pinned-palette'),
                child: _buildGatePalette(dense: true),
              ),
            ),
            if (!runningAsQuantumComposer()) ...[
              const SizedBox(width: 8),
              _buildCompactCheckAction(),
            ],
          ],
        ),
      ],
    );
  }

  /// Check beside the pinned palette in the compact-height layout (v2.6
  /// M12F, M12E-O01): on a short landscape phone the full Check Result
  /// button sits at the end of a long page, far below the circuit. This is
  /// the same action ([_checkResultAction]) in a single compact control,
  /// not a second toolbar; the full button, the feedback and the explicit
  /// check are unchanged.
  Widget _buildCompactCheckAction() {
    final action = _checkResultAction;
    return Tooltip(
      message: 'Check Result',
      child: Semantics(
        button: true,
        enabled: action != null,
        label: 'Check Result',
        excludeSemantics: true,
        onTap: action,
        child: FilledButton.icon(
          key: const ValueKey('compact-height-check-action'),
          onPressed: action,
          icon: Icon(
            _levelSolved
                ? Icons.check_circle_outline
                : Icons.play_arrow_rounded,
            size: 16,
          ),
          label: const Text('Check'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF7C3AED),
            foregroundColor: Colors.white,
            disabledBackgroundColor: QubitQuestColors.disabled,
            disabledForegroundColor: Colors.white70,
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
    );
  }

  /// Height the two-column landscape layout leaves for the circuit card
  /// after the goal or task panel, the gate palette and their gaps
  /// (v2.6 M12D.1). Used by that layout and to choose compact height.
  double _landscapeCircuitBudget({
    required double availableHeight,
    required bool short,
  }) {
    final double gap = short ? 6 : 10;
    final double toolbarHeight = short ? 76 : 116;
    final double goalHeight = _landscapeGoalHeight(
      availableHeight: availableHeight,
      short: short,
    );
    return math.max(
      0,
      availableHeight -
          toolbarHeight -
          gap -
          (goalHeight > 0 ? goalHeight + gap : 0),
    );
  }

  double _landscapeGoalHeight({
    required double availableHeight,
    required bool short,
  }) {
    if (runningAsQuantumComposer()) return 0;
    if (_masteryTaskPresentation != null) {
      return math.min(320, availableHeight * .42);
    }
    // The goal prose follows the system text scale (M12D, M12C-N05), so
    // its slot does too.
    return MediaQuery.textScalerOf(context).scale(short ? 58 : 68);
  }

  /// The circuit card's natural height at scale 1: every wire, the last
  /// gate and its shadow, and the card padding (v2.6 M12D.1).
  double _naturalCircuitCardHeight({required bool compact}) {
    return CircuitLayoutMetrics.drawingHeight(_numQubits) +
        _circuitCardPadding(compact: compact).vertical;
  }

  /// Share of the landscape row taken by the result column (flex 32 of 100).
  static const double _landscapeResultColumnShare = .32;

  /// Smallest width and height, at 1× text, at which the landscape result
  /// column lays out two state panels and Check without overflow
  /// (v2.6 M12D.1; measured at 732–914 dp: 222 dp wide overflows, 237 dp
  /// fits). Scaled by the system text size.
  static const double _landscapeResultColumnMinExtent = 230;

  /// Set by the layout pass: the compact-height layout is showing
  /// (v2.6 M12D.1).
  bool _compactHeightLayout = false;
  final GlobalKey _portraitCheckAreaKey = GlobalKey();
  final GlobalKey _checkFeedbackAreaKey = GlobalKey();

  /// Display scale of the circuit on tablet layouts (v2.6 M12B): a larger
  /// wire pitch and larger gates, up to 1.5×, while the whole drawing stays
  /// within about half of the available height.
  double _tabletCircuitScale(double availableHeight) {
    final override = debugQuantumComposerCircuitScale;
    if (override != null) return override;
    final drawing = CircuitLayoutMetrics.drawingHeight(_numQubits);
    return ((availableHeight * .5) / drawing).clamp(1.0, 1.5).toDouble();
  }

  Widget _buildPortraitComposerLayout({
    required Widget circuitCard,
    required Widget statePanel,
    required bool short,
    required double availableHeight,
    double circuitScale = 1.0,
    bool densePalette = true,
    bool includePalette = true,
    bool uncappedGoal = false,
  }) {
    const double sectionGap = 8;
    final bool composer = runningAsQuantumComposer();
    final metrics = CircuitCanvasMetrics.calculate(
      qubitCount: _numQubits,
      orientation: Orientation.portrait,
      availableHeight: availableHeight,
      cardPadding: _circuitCardPadding(compact: short),
    );
    final double circuitHeight = circuitScale == 1.0
        ? metrics.height
        : metrics.drawingHeight * circuitScale +
            _circuitCardPadding(compact: short).vertical;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!composer) ...[
          _buildPortraitGoalSection(short: short, uncapped: uncappedGoal),
          const SizedBox(height: sectionGap),
        ],
        SizedBox(height: circuitHeight, child: circuitCard),
        const SizedBox(height: sectionGap),
        if (includePalette) ...[
          _buildGatePalette(dense: densePalette),
          const SizedBox(height: sectionGap),
        ],
        statePanel,
        if (!composer) ...[
          const SizedBox(height: sectionGap),
          KeyedSubtree(
            key: _portraitCheckAreaKey,
            child: _buildPortraitCheckArea(compact: short),
          ),
        ],
      ],
    );
  }

  Widget _buildPortraitStateSection({
    required bool short,
    bool sideBySide = false,
    double sideBySideMaxHeight = double.infinity,
  }) {
    final List<Complex>? targetStateVector =
        runningAsQuantumComposer() ? null : _targetStateVector();
    final String? targetExpression = _targetStateDisplayExpression();
    final String? targetExpressionLabel = _targetStateDisplayLabel();

    if (targetStateVector == null) {
      return _buildStatePanel(
        summaryTitle: 'Current State',
        tone: StateVectorDisplayTone.current,
        showHeader: false,
        showToggleInSummary: true,
        showSummarySubtitle: false,
        dense: true,
        contentDriven: true,
      );
    }

    final Widget currentPanel = _buildStatePanel(
          summaryTitle: 'Current State',
          tone: StateVectorDisplayTone.current,
          showHeader: false,
          showToggleInSummary: true,
          showSummarySubtitle: false,
          showVisibilityControl: false,
          nonZeroOnly: _sharedNonZeroOnly,
          visibilityControl: _buildSharedStateFilterControl(),
          dense: true,
          contentDriven: !sideBySide,
          shrinkToContent: sideBySide,
        );
    final Widget targetPanel = _buildStatePanel(
          stateVector: targetStateVector,
          summaryTitle: 'Target State',
          stateExpressionLabel: targetExpressionLabel,
          stateExpression: targetExpression,
          tone: StateVectorDisplayTone.target,
          showHeader: false,
          showToggleInSummary: true,
          showSummarySubtitle: false,
          showVisibilityControl: false,
          nonZeroOnly: _sharedNonZeroOnly,
          dense: true,
          contentDriven: !sideBySide,
          shrinkToContent: sideBySide,
        );
    if (sideBySide) {
      // Tablet portrait (v2.6 M12B): current and target side by side,
      // each sized to its own rows and scrolling beyond the cap.
      Widget capped(Widget panel) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: sideBySideMaxHeight),
            child: panel,
          );
      return Row(
        key: const ValueKey('portrait-state-section'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: capped(currentPanel)),
          const SizedBox(width: 10),
          Expanded(child: capped(targetPanel)),
        ],
      );
    }
    return Column(
      key: const ValueKey('portrait-state-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        currentPanel,
        SizedBox(height: short ? 6 : 8),
        targetPanel,
      ],
    );
  }

  String? _targetStateDisplayExpression() {
    final String? expression = widget.level.targetStateExpression?.trim();
    if (expression == null || expression.isEmpty) {
      return null;
    }
    return targetStateDisplayContent(
      expression: expression,
      semanticLabel: widget.level.targetStateLabel,
    ).mathExpression;
  }

  String? _targetStateDisplayLabel() {
    final String? expression = widget.level.targetStateExpression?.trim();
    if (expression == null || expression.isEmpty) {
      return null;
    }
    return targetStateDisplayContent(
      expression: expression,
      semanticLabel: widget.level.targetStateLabel,
    ).semanticLabel;
  }

  Widget _buildSharedStateFilterControl() {
    return InkWell(
      onTap: () {
        setState(() => _sharedNonZeroOnly = !_sharedNonZeroOnly);
      },
      borderRadius: BorderRadius.circular(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.scale(
            scale: 0.52,
            child: Checkbox(
              value: _sharedNonZeroOnly,
              onChanged: (value) {
                setState(() => _sharedNonZeroOnly = value ?? false);
              },
              activeColor: qqCyan,
              checkColor: Colors.black,
              side: BorderSide(
                color: Colors.white.withValues(alpha: 0.54),
                width: 1,
              ),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ),
          Text(
            'Non-zero only',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLandscapeComposerLayout({
    required Widget Function(double scale) circuitCardFor,
    required bool short,
    required double availableHeight,
    double circuitScale = 1.0,
  }) {
    final double gap = short ? 6 : 10;
    final double toolbarHeight = short ? 76 : 116;
    final double actionHeight = _landscapeActionHeight(short: short);
    final List<Complex>? targetStateVector =
        runningAsQuantumComposer() ? null : _targetStateVector();
    final bool showGoal = !runningAsQuantumComposer();
    final double goalHeight = _landscapeGoalHeight(
      availableHeight: availableHeight,
      short: short,
    );
    final double circuitAvailableHeight = _landscapeCircuitBudget(
      availableHeight: availableHeight,
      short: short,
    );
    final metrics = CircuitCanvasMetrics.calculate(
      qubitCount: _numQubits,
      orientation: Orientation.landscape,
      availableHeight: circuitAvailableHeight,
      cardPadding: _circuitCardPadding(compact: short),
    );
    // The tablet scale never exceeds the height left for the circuit after
    // the goal and palette (M12B on-device finding: with Mastery 45's tall
    // task panel a screen-based 1.5× hid q4).
    final padding = _circuitCardPadding(compact: short);
    final double scale = circuitScale == 1.0
        ? 1.0
        : math.min(
            circuitScale,
            math.max(
                1.0,
                (circuitAvailableHeight - padding.vertical) /
                    metrics.drawingHeight));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 68,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showGoal) ...[
                SizedBox(
                  height: goalHeight,
                  child: _buildGoalBanner(compact: short),
                ),
                SizedBox(height: gap),
              ],
              SizedBox(
                height: scale == 1.0
                    ? metrics.height
                    : metrics.drawingHeight * scale + padding.vertical,
                child: circuitCardFor(scale),
              ),
              SizedBox(height: gap),
              SizedBox(
                height: toolbarHeight,
                child: _buildGatePalette(dense: short),
              ),
            ],
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          flex: 32,
          child: _buildLandscapeResultColumn(
            targetStateVector: targetStateVector,
            actionHeight: actionHeight,
            gap: gap,
            short: short,
            // Tablets (v2.6 M12B, M12A-D07): panels take the rows they
            // need instead of stretching two rows to full height.
            fitContent: circuitScale != 1.0,
            maxActionHeight: availableHeight * .5,
          ),
        ),
      ],
    );
  }

  double _landscapeActionHeight({required bool short}) {
    if (runningAsQuantumComposer()) {
      return 0;
    }
    if (_adaptiveInsight != null && !_adaptiveInsightDismissed) {
      return short ? 176 : 196;
    }
    if (_checkFeedbackTitle != null) {
      return short ? 98 : 108;
    }
    if (_usesEarlyMasteryVisualGrammar) return 48;
    return short ? 40 : 44;
  }

  Widget _buildLandscapeResultColumn({
    required List<Complex>? targetStateVector,
    required double actionHeight,
    required double gap,
    required bool short,
    bool fitContent = false,
    double maxActionHeight = 0,
  }) {
    final bool hasTargetState = targetStateVector != null;
    final String? targetExpression = _targetStateDisplayExpression();
    final String? targetExpressionLabel = _targetStateDisplayLabel();
    final Widget currentStatePanel = _buildStatePanel(
      summaryTitle: 'Current State',
      tone: StateVectorDisplayTone.current,
      showHeader: false,
      showToggleInSummary: true,
      showSummarySubtitle: false,
      showVisibilityControl: !hasTargetState,
      nonZeroOnly: hasTargetState ? _sharedNonZeroOnly : null,
      visibilityControl:
          hasTargetState ? _buildSharedStateFilterControl() : null,
      dense: true,
      shrinkToContent: fitContent,
    );
    final Widget? targetStatePanel = targetStateVector == null
        ? null
        : _buildStatePanel(
            stateVector: targetStateVector,
            summaryTitle: 'Target State',
            stateExpressionLabel: targetExpressionLabel,
            stateExpression: targetExpression,
            tone: StateVectorDisplayTone.target,
            showHeader: false,
            showToggleInSummary: true,
            showSummarySubtitle: false,
            showVisibilityControl: false,
            nonZeroOnly: _sharedNonZeroOnly,
            dense: true,
            shrinkToContent: fitContent,
          );
    Widget slot(Widget panel) => fitContent
        ? Flexible(fit: FlexFit.loose, child: panel)
        : Expanded(child: panel);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        slot(currentStatePanel),
        if (targetStatePanel != null) ...[
          SizedBox(height: gap),
          slot(targetStatePanel),
        ],
        if (actionHeight > 0) ...[
          SizedBox(height: gap),
          if (_checkFeedbackTitle == null)
            SizedBox(
              height: actionHeight,
              child: _buildCheckActionArea(compact: short),
            )
          else
            // Check feedback takes the height its full text needs (v2.6
            // M12D, M12C-N01). The state panels give way; only an extreme
            // case (very large text on a short screen) scrolls here.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(actionHeight, maxActionHeight),
              ),
              child: SingleChildScrollView(
                key: const ValueKey('composer-check-action-scroll'),
                child: _buildCheckActionArea(
                  compact: short,
                  scrollable: true,
                ),
              ),
            ),
        ],
      ],
    );
  }

  List<Widget> _buildAppBarActions(bool compact) {
    final capabilities = ComposerSelectedGateCapabilities.forSelection(
      _circuit,
      _selectedGateId,
    );
    return [
      if (capabilities.supports(ComposerSelectedGateAction.inspect)) ...[
        _buildInspectGateHeaderAction(compact: compact),
        SizedBox(width: compact ? 6 : 8),
      ],
      if (capabilities.supports(ComposerSelectedGateAction.replace)) ...[
        _buildReplaceGateHeaderAction(compact: compact),
        SizedBox(width: compact ? 6 : 8),
      ],
      if (capabilities.supports(ComposerSelectedGateAction.editAngle)) ...[
        _buildEditAngleHeaderAction(compact: compact),
        SizedBox(width: compact ? 6 : 8),
      ],
      if (capabilities.supports(ComposerSelectedGateAction.duplicate)) ...[
        _buildDuplicateGateHeaderAction(compact: compact),
        SizedBox(width: compact ? 6 : 8),
      ],
      _buildNotebookHeaderAction(compact: compact),
      SizedBox(width: compact ? 6 : 8),
      _buildMenuHeaderAction(compact: compact),
      SizedBox(width: compact ? 10 : 12),
    ];
  }

  Widget _buildInspectGateHeaderAction({required bool compact}) {
    final content = compact
        ? const _HeaderActionShell(
            size: 34,
            child: Icon(Icons.info_outline_rounded, size: 18, color: qqCyan),
          )
        : SizedBox(
            width: 52,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _HeaderActionShell(
                  size: 32,
                  child:
                      Icon(Icons.info_outline_rounded, size: 17, color: qqCyan),
                ),
                const SizedBox(height: 2),
                Text(
                  'Inspect',
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 9,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          );
    return Semantics(
      label: 'Inspect gate',
      button: true,
      child: Tooltip(
        message: 'Inspect gate',
        child: InkWell(
          key: const ValueKey('inspect-selected-gate'),
          onTap: _inspectSelectedGate,
          borderRadius: BorderRadius.circular(16),
          child: content,
        ),
      ),
    );
  }

  Widget _buildReplaceGateHeaderAction({required bool compact}) {
    final content = compact
        ? _HeaderActionShell(
            size: 34,
            child: Icon(Icons.swap_horiz_rounded, size: 19, color: qqPurple),
          )
        : SizedBox(
            width: 54,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _HeaderActionShell(
                  size: 32,
                  child: Icon(
                    Icons.swap_horiz_rounded,
                    size: 18,
                    color: qqPurple,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Replace',
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 9,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          );
    return Semantics(
      label: 'Replace gate',
      button: true,
      child: Tooltip(
        message: 'Replace gate',
        child: InkWell(
          key: const ValueKey('replace-selected-gate'),
          onTap: _replaceSelectedGate,
          borderRadius: BorderRadius.circular(16),
          child: content,
        ),
      ),
    );
  }

  Widget _buildEditAngleHeaderAction({required bool compact}) {
    final content = compact
        ? _HeaderActionShell(
            size: 34,
            child: Icon(Icons.tune_rounded, size: 18, color: qqCyan),
          )
        : SizedBox(
            width: 62,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _HeaderActionShell(
                  size: 32,
                  child: Icon(Icons.tune_rounded, size: 17, color: qqCyan),
                ),
                const SizedBox(height: 2),
                Text(
                  'Edit angle',
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 9,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          );
    return Semantics(
      label: 'Edit angle',
      button: true,
      child: Tooltip(
        message: 'Edit angle',
        child: InkWell(
          key: const ValueKey('edit-selected-gate-angle'),
          onTap: _editSelectedRotationAngle,
          borderRadius: BorderRadius.circular(16),
          child: content,
        ),
      ),
    );
  }

  Widget _buildDuplicateGateHeaderAction({required bool compact}) {
    final content = compact
        ? _HeaderActionShell(
            size: 34,
            child: Icon(Icons.copy_rounded, size: 17, color: qqCyan),
          )
        : SizedBox(
            width: 58,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _HeaderActionShell(
                  size: 32,
                  child: Icon(Icons.copy_rounded, size: 16, color: qqCyan),
                ),
                const SizedBox(height: 2),
                Text(
                  'Duplicate',
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 9,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          );
    return Semantics(
      label: 'Duplicate gate',
      button: true,
      child: Tooltip(
        message: 'Duplicate gate',
        child: InkWell(
          key: const ValueKey('duplicate-selected-gate'),
          onTap: _duplicateSelectedGate,
          borderRadius: BorderRadius.circular(16),
          child: content,
        ),
      ),
    );
  }

  Widget _buildMenuHeaderAction({required bool compact}) {
    final menuButton = PopupMenuButton<String>(
      key: const ValueKey('composer-menu'),
      tooltip: 'Menu',
      color: qqCard,
      offset: const Offset(0, 10),
      onSelected: _selectComposerMenuAction,
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'matrix',
          child: ListTile(
            leading: Icon(Icons.grid_on, color: Colors.white),
            title: Text(
              'Operator Matrix',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
        const PopupMenuItem(
          key: ValueKey('clear-circuit'),
          value: 'clear',
          child: ListTile(
            leading: Icon(Icons.cleaning_services, color: Colors.white),
            title: Text(
              'Clear',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
        if (_hints.isNotEmpty && !runningAsQuantumComposer())
          PopupMenuItem(
            value: 'hint',
            child: ListTile(
              leading: const Icon(
                Icons.lightbulb_outline,
                color: qqYellow,
              ),
              title: Text(
                _currentHintIndex < 0
                    ? 'Hint'
                    : 'Hint ${_currentHintIndex + 1}/${_hints.length}',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
      ],
      child: _HeaderActionShell(
        size: compact ? 34 : 32,
        child: Icon(
          Icons.settings_outlined,
          size: compact ? 18 : 17,
          color: Colors.white.withValues(alpha: 0.94),
        ),
      ),
    );

    if (compact) return menuButton;

    return SizedBox(
      width: 54,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          menuButton,
          const SizedBox(height: 2),
          Text(
            'Menu',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 9,
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotebookHeaderAction({required bool compact}) {
    return Tooltip(
      message: 'Quantum Notebook',
      child: ScaleTransition(
        scale: _notebookPulseScale,
        child: InkWell(
          onTap: _openQuantumNotebook,
          borderRadius: BorderRadius.circular(16),
          child: compact
              ? _NotebookAttentionBadge(
                  visible: _hasUnopenedNotebookEntries,
                  child: _HeaderActionShell(
                    child: Icon(
                      Icons.school_outlined,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.94),
                    ),
                  ),
                )
              : SizedBox(
                  width: 54,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _NotebookAttentionBadge(
                        visible: _hasUnopenedNotebookEntries,
                        child: _HeaderActionShell(
                          size: 32,
                          child: Icon(
                            Icons.school_outlined,
                            size: 17,
                            color: Colors.white.withValues(alpha: 0.94),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Notebook',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 9,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  bool runningAsQuantumComposer() => widget.levelId == -1;

  bool get _usesEarlyMasteryVisualGrammar =>
      widget.activityDomain == NumericActivityDomain.historicalMastery &&
      const {65, 67, 70, 72, 73, 74, 75, 76, 77, 78, 79, 80}
          .contains(widget.levelId);

  String _goalTitle() {
    if (runningAsQuantumComposer()) {
      return 'Composer';
    }
    return widget.level.title ??
        LevelHeaderRouter.displayLabel(widget.levelId,
            activityDomain: widget.activityDomain);
  }

  MasteryChallengePresentation? get _masteryTaskPresentation =>
      mastery2Presentations[widget.masteryChallenge?.semanticId];

  Widget _buildGoalBanner({required bool compact, bool uncapped = false}) {
    final bool canShowHint = _hints.isNotEmpty && !runningAsQuantumComposer();
    final presentation = _masteryTaskPresentation;
    // In the compact-height layout (v2.6 M12D.1) the page itself scrolls,
    // so the task is shown whole rather than in a second scroll area.
    Widget capped({
      required double maxHeight,
      Key? scrollKey,
      required Widget child,
    }) =>
        uncapped
            ? child
            : ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: SingleChildScrollView(key: scrollKey, child: child),
              );

    return Container(
      padding: EdgeInsets.fromLTRB(
        compact ? 10 : 12,
        compact ? 6 : 9,
        compact ? 4 : 8,
        compact ? 6 : 9,
      ),
      decoration: BoxDecoration(
        color: qqCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: qqComposerCardBorder.color),
      ),
      child: Row(
        children: [
          Icon(
            Icons.flag_outlined,
            color: qqYellow,
            size: compact ? 18 : 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: presentation != null
                ? capped(
                    maxHeight: math.min(
                      320,
                      MediaQuery.sizeOf(context).height * .4,
                    ),
                    scrollKey: const ValueKey('mastery-composer-task-scroll'),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('TASK', style: QubitQuestTypography.label),
                          const SizedBox(height: QubitQuestSpacing.compact),
                          MasteryEvidenceView(
                            presentation: presentation,
                            includeQuestion: true,
                          ),
                        ],
                      ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Goal:',
                        style: TextStyle(
                          color: qqPurple,
                          fontSize: compact ? 12.5 : 14,
                          fontWeight: FontWeight.w900,
                          height: 1.18,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: capped(
                          // Grows with the system text scale, like the
                          // goal prose itself (v2.6 M12D, M12C-N05).
                          maxHeight: MediaQuery.textScalerOf(context)
                              .scale(compact ? 58 : 72),
                          child: LatexText(
                              math: _taskDescription,
                              textStyle: TextStyle(
                                color: Colors.white,
                                // Prose follows the system text scale like
                                // the formulas (v2.6 M12D, M12C-N05).
                                fontSize: MediaQuery.textScalerOf(context)
                                    .scale(compact ? 12.5 : 14),
                                fontWeight: FontWeight.w700,
                                height: 1.18,
                              ),
                              inlineMathColor: qqGreen,
                              // Em-sized formulas: Lesson 69's 1/√8 keeps
                              // legible digits instead of being squeezed
                              // into one line height (M12C-N05).
                              mathFontSize: compact ? 12.5 : 14,
                              inlineMathHeight: compact ? 12.5 : 14,
                              displayMathHeight: compact ? 18 : 20,
                              keepKetsTogether: true,
                            ),
                        ),
                      ),
                    ],
                  ),
          ),
          if (canShowHint) ...[
            const SizedBox(width: 6),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed:
                  _currentHintIndex < _hints.length - 1 ? _showNextHint : null,
              icon: const Icon(Icons.help_outline),
              iconSize: compact ? 20 : 21,
              color: Colors.white.withValues(alpha: 0.72),
              disabledColor: const Color(0xFF6B7890),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(
                width: 28,
                height: 28,
              ),
              splashRadius: 16,
              tooltip: _currentHintIndex < 0
                  ? 'Hint'
                  : 'Hint ${_currentHintIndex + 1}/${_hints.length}',
            ),
          ],
        ],
      ),
    );
  }

  void _showComposerIntro() {
    showDialog<void>(
      context: context,
      builder: (context) {
        return QubitQuestDialog(
          title: 'Composer',
          actions: [
            QubitQuestDialogButton.primary(
              label: 'Start Composing',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
          child: Text(
            _taskDescription,
            style: const TextStyle(
              color: Color(0xFFD6E3F8),
              fontSize: 14,
              height: 1.42,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      },
    );
  }

  Widget _buildCircuitCard({
    bool compact = false,
    bool showHeader = true,
    double scale = 1.0,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: qqCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: qqComposerCardBorder.color),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: _circuitCardPadding(compact: compact),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader) ...[
            _buildCircuitSurfaceHeader(
              compact: compact,
              isDraggingGate: _isCircuitDragActive,
            ),
            SizedBox(height: compact ? 5 : 7),
          ],
          Expanded(
            child: ComposerCircuitCanvas(
              scale: scale,
              measurementPlacement:
                  _exposesMeasurementPlacement && _placingMeasurement,
              onMeasurementPlaced: () =>
                  setState(() => _placingMeasurement = false),
              circuit: _circuit,
              selectedGateId: _selectedGateId,
              onGateTap: _handleCircuitTap,
              onDropRequested: _handleGateDrop,
              onPlacedGateDragStarted: (source) {
                if (mounted) setState(() => _selectedGateId = source.id);
              },
              onDeletePlacedGateRequested: _handlePlacedGateDeleteRequested,
              onDragActiveChanged: (active) {
                if (mounted && _isCircuitDragActive != active) {
                  setState(() => _isCircuitDragActive = active);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  EdgeInsets _circuitCardPadding({required bool compact}) {
    return EdgeInsets.fromLTRB(
      compact ? 8 : 12,
      compact ? 6 : 9,
      compact ? 8 : 12,
      compact ? 6 : 10,
    );
  }

  Widget _buildCircuitSurfaceHeader({
    required bool compact,
    required bool isDraggingGate,
  }) {
    final String instruction = isDraggingGate
        ? 'Release on a highlighted slot'
        : (compact ? 'Build circuit' : _currentInstructionMessage);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: compact ? 28 : 32,
              height: compact ? 28 : 32,
              decoration: BoxDecoration(
                color:
                    isDraggingGate ? qqCyan.withValues(alpha: 0.16) : qqCard2,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: isDraggingGate ? qqCyan : qqComposerInnerBorder.color,
                ),
              ),
              child: Icon(
                runningAsQuantumComposer()
                    ? Icons.tune_outlined
                    : Icons.flag_outlined,
                color: qqCyan,
                size: compact ? 16 : 18,
              ),
            ),
            SizedBox(width: compact ? 8 : 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    runningAsQuantumComposer()
                        ? 'Sandbox'
                        : LevelHeaderRouter.displayLabel(widget.levelId,
                            activityDomain: widget.activityDomain),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.52),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.0,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    _goalTitle(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 16 : 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 6 : 7),
        Row(
          children: [
            Container(
              width: 3,
              height: compact ? 18 : 20,
              decoration: BoxDecoration(
                color: isDraggingGate ? qqCyan : qqPurple,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            SizedBox(width: compact ? 7 : 8),
            Icon(
              isDraggingGate ? Icons.add_box_outlined : Icons.timeline,
              color: qqCyan,
              size: compact ? 14 : 15,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                instruction,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: compact ? 12 : 13,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCheckResultButton({required bool compact}) {
    if (_usesEarlyMasteryVisualGrammar) {
      return QubitQuestActionButton(
        key: ValueKey('mastery-composer-check-${widget.levelId}'),
        label: 'Check Result',
        icon: _levelSolved
            ? Icons.check_circle_outline
            : Icons.play_arrow_rounded,
        onPressed: _checkResultAction,
      );
    }

    const Color checkSurfaceTop = Color(0xFFA855F7);
    const Color checkSurfaceMiddle = Color(0xFF8B4BE8);
    const Color checkSurfaceBottom = Color(0xFF5B21B6);
    const Color checkSurfaceBorder = Color(0xFF3B1B75);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            checkSurfaceTop,
            checkSurfaceMiddle,
            checkSurfaceBottom,
          ],
          stops: [0.0, 0.52, 1.0],
        ),
        border: Border.all(
          color: checkSurfaceBorder.withValues(alpha: 0.86),
          width: 1.15,
        ),
        boxShadow: [
          BoxShadow(
            color: checkSurfaceBottom.withValues(alpha: 0.30),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: const Color(0xFF240D4F).withValues(alpha: 0.38),
            blurRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: _checkResultAction,
        icon: Icon(
          _levelSolved ? Icons.check_circle_outline : Icons.play_arrow_rounded,
          size: compact ? 16 : 18,
        ),
        label: const Text('Check Result'),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white70,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 14,
            vertical: compact ? 7 : 9,
          ),
          textStyle: TextStyle(
            fontSize: compact ? 12 : 13,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildPortraitCheckArea({required bool compact}) {
    if (runningAsQuantumComposer()) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _usesEarlyMasteryVisualGrammar ? 48 : (compact ? 32 : 34),
          child: _buildCheckResultButton(compact: true),
        ),
        if (_checkFeedbackTitle != null) ...[
          SizedBox(height: compact ? 5 : 6),
          KeyedSubtree(
            key: _checkFeedbackAreaKey,
            child: _buildCheckFeedbackBanner(compact: compact),
          ),
        ],
        if (_adaptiveInsight != null && !_adaptiveInsightDismissed) ...[
          SizedBox(height: compact ? 5 : 6),
          Flexible(
            child: _buildAdaptiveLearningCard(compact: compact),
          ),
        ],
      ],
    );
  }

  Widget _buildCheckActionArea({
    required bool compact,
    bool scrollable = false,
  }) {
    if (runningAsQuantumComposer()) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _usesEarlyMasteryVisualGrammar ? 48 : (compact ? 40 : 44),
          child: _buildCheckResultButton(compact: compact),
        ),
        if (_checkFeedbackTitle != null) ...[
          SizedBox(height: compact ? 6 : 8),
          _buildCheckFeedbackBanner(compact: compact),
        ],
        if (_adaptiveInsight != null && !_adaptiveInsightDismissed) ...[
          SizedBox(height: compact ? 6 : 8),
          if (scrollable)
            _buildAdaptiveLearningCard(compact: compact)
          else
            Flexible(
              child: _buildAdaptiveLearningCard(compact: compact),
            ),
        ],
      ],
    );
  }

  Widget _buildAdaptiveLearningCard({required bool compact}) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: compact ? 108 : 148,
      ),
      child: AdaptiveLearningCard(
        insight: _adaptiveInsight!,
        compact: compact,
        onReviewNotebook:
            _canReviewMappedNotebookEntry ? _openQuantumNotebook : null,
        onDismiss: _dismissAdaptiveInsight,
      ),
    );
  }

  Widget _buildCheckFeedbackBanner({required bool compact}) {
    final Color accent = _checkFeedbackSuccess
        ? QubitQuestColors.success
        : QubitQuestColors.warning;
    final IconData icon =
        _checkFeedbackSuccess ? Icons.emoji_events_outlined : Icons.refresh;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 7 : 9,
      ),
      decoration: BoxDecoration(
        color: QubitQuestColors.surfaceInsetRaised,
        borderRadius: QubitQuestRadii.card,
        border: Border.fromBorderSide(QubitQuestBorders.soft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedScale(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            scale: _checkFeedbackSuccess ? 1.08 : 1.0,
            child: Icon(icon, color: accent, size: compact ? 16 : 18),
          ),
          const SizedBox(width: 8),
          // The whole explanation wraps (v2.6 M12D, M12C-N01): it is the
          // learner's only account of why a Check failed, so it is never
          // cut to a line budget. The banner is content-sized; portrait
          // pages scroll and the landscape action column fits it.
          Expanded(
            child: Semantics(
              key: const ValueKey('composer-check-feedback'),
              liveRegion: true,
              child: Text(
                '${_checkFeedbackTitle!}: ${_checkFeedbackMessage!}',
                style: QubitQuestTypography.supporting.copyWith(
                  color: QubitQuestColors.textBody,
                  fontSize: compact ? 11 : 12,
                ),
                softWrap: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _placingMeasurement = false;

  /// Set by the layout pass: the current layout is a tablet layout.
  bool _tabletLayout = false;

  /// v2.6 M12B (M12A-D06): measurement placement is offered only by hosts
  /// that can run measured circuits; this native Composer cannot.
  bool get _exposesMeasurementPlacement =>
      _ownsSandboxWorkspace && widget.capabilities.exposesMeasurementPlacement;

  /// Deliberate recovery for a saved circuit that already contains
  /// measurements: confirms, then removes only the measurement operations.
  Future<void> _confirmRemoveMeasurements() async {
    final ids = [for (final m in _circuit.measurements) m.id];
    if (ids.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => QubitQuestDialog(
        title: 'Remove measurements?',
        actions: [
          QubitQuestDialogButton.secondary(
            label: 'Cancel',
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          QubitQuestDialogButton.primary(
            label: 'Remove measurements',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: Text(
          'This removes ${ids.length == 1 ? 'the measurement' : 'all ${ids.length} measurements'} '
          'from the circuit. Every gate stays in place and in order, and the '
          'circuit’s final state is shown again.',
          style: _dialogBodyStyle,
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    for (final id in ids) {
      _circuit.removeMeasurementWithOutcome(id);
    }
    if (mounted) setState(() => _placingMeasurement = false);
  }

  Widget _buildGatePalette({required bool dense}) {
    return ComposerGatePalette(
      onMeasurementTap: _exposesMeasurementPlacement
          ? () => setState(() => _placingMeasurement = !_placingMeasurement)
          : null,
      gates: _availableGates,
      dense: dense,
      onGateTap: (_) => _setInteractionMode(SelectedGateType.none),
      onInspectGate: _inspectPaletteGate,
    );
  }

  List<Complex> _targetStateVector() {
    return _solutionVector.map((col) => col.first).toList();
  }

  Widget _buildStatePanel({
    bool secondary = false,
    List<Complex>? stateVector,
    List<Complex>? targetStateVector,
    String? title,
    String? summaryTitle,
    String? summarySubtitle,
    String? stateExpressionLabel,
    String? stateExpression,
    StateVectorDisplayTone tone = StateVectorDisplayTone.current,
    bool showHeader = true,
    bool showToggleInSummary = false,
    bool showSummarySubtitle = true,
    bool showVisibilityControl = true,
    bool? nonZeroOnly,
    Widget? visibilityControl,
    bool dense = false,
    bool contentDriven = false,
    bool shrinkToContent = false,
  }) {
    if (_circuit.hasMeasurements) {
      return UnexecutedMeasuredCircuit(
        measurementCount: _circuit.measurements.length,
        // Offered once, on the current-state panel of the owned Sandbox.
        onRemoveMeasurements:
            _ownsSandboxWorkspace && summaryTitle != 'Target State'
                ? _confirmRemoveMeasurements
                : null,
      );
    }
    return Container(
      key: ValueKey(
        summaryTitle == 'Target State'
            ? 'composer-target-state-panel'
            : 'composer-current-state-panel',
      ),
      padding: EdgeInsets.all(dense ? 4.0 : (secondary ? 5.0 : 7.0)),
      decoration: BoxDecoration(
        color: secondary ? qqCard.withValues(alpha: 0.78) : qqCard,
        borderRadius: BorderRadius.circular(secondary ? 10.0 : 12.0),
        border: Border.all(
          color: secondary
              ? qqComposerInnerBorder.color
              : qqComposerCardBorder.color,
          width: qqComposerCardBorder.width,
        ),
      ),
      child: StateVectorDisplay(
        stateVector: stateVector ?? _circuit.currentState.stateVector,
        numQubits: _numQubits,
        targetStateVector: targetStateVector,
        titleOverride: title,
        summaryTitleOverride: summaryTitle,
        summarySubtitleOverride: summarySubtitle,
        stateExpressionLabel: stateExpressionLabel,
        stateExpression: stateExpression,
        tone: tone,
        showHeader: showHeader,
        showToggleInSummary: showToggleInSummary,
        showSummarySubtitle: showSummarySubtitle,
        showVisibilityControl: showVisibilityControl,
        nonZeroOnlyOverride: nonZeroOnly,
        visibilityControlOverride: visibilityControl,
        dense: dense,
        contentDriven: contentDriven,
        shrinkToContent: shrinkToContent,
        // Long (3+ qubit) states wrap by whole terms on tablets
        // (M12A-D13); phones keep their scrollable single line.
        wrapStateExpression: _numQubits >= 3 && _tabletLayout,
      ),
    );
  }
}

class _HeaderActionShell extends StatelessWidget {
  final Widget child;
  final double size;

  const _HeaderActionShell({
    required this.child,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    if (CanonicalMasteryHeaderActionScope.isActive(context)) {
      return LevelHeaderActionShell(size: 44, child: child);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _QuantumComposerState.qqCard2,
        shape: BoxShape.circle,
        border: Border.all(
          color: _QuantumComposerState.qqComposerCardBorder.color,
        ),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

class _NotebookAttentionBadge extends StatelessWidget {
  const _NotebookAttentionBadge({
    required this.visible,
    required this.child,
  });

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (visible)
          Positioned(
            top: -1,
            right: -1,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: _QuantumComposerState.qqYellow,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _QuantumComposerState.qqBlack,
                  width: 1.5,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MasteryChallengeCompletionBody extends StatefulWidget {
  const _MasteryChallengeCompletionBody({
    required this.challengeTitle,
    required this.keyInsight,
    required this.solutionExplanation,
  });

  final String challengeTitle;
  final String keyInsight;
  final String? solutionExplanation;

  @override
  State<_MasteryChallengeCompletionBody> createState() =>
      _MasteryChallengeCompletionBodyState();
}

class _MasteryChallengeCompletionBodyState
    extends State<_MasteryChallengeCompletionBody> {
  bool _showFullSolution = false;

  @override
  Widget build(BuildContext context) {
    final fullSolution = widget.solutionExplanation?.trim();
    final hasFullSolution = fullSolution != null && fullSolution.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: QubitQuestDialog.cyan.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: QubitQuestDialog.cyan.withValues(alpha: 0.32),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: QubitQuestDialog.cyan.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: QubitQuestDialog.borderColor),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_outlined,
                    color: QubitQuestDialog.cyan,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.challengeTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          height: 1.16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Solved. You can review the completed circuit or continue to the next challenge.',
                        style: TextStyle(
                          color: QubitQuestDialog.mutedText,
                          fontSize: 13,
                          height: 1.32,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Key Insight',
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            letterSpacing: 0.4,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: QubitQuestDialog.innerColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: QubitQuestDialog.borderSoftColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              widget.keyInsight,
              style: const TextStyle(
                color: Color(0xFFD6E3F8),
                fontSize: 14,
                height: 1.42,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (hasFullSolution) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: QubitQuestDialog.cyan,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              onPressed: () {
                setState(() {
                  _showFullSolution = !_showFullSolution;
                });
              },
              icon: Icon(
                _showFullSolution
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 18,
              ),
              label: Text(
                _showFullSolution ? 'Hide Full Solution' : 'View Full Solution',
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: DecoratedBox(
              decoration: BoxDecoration(
                color: QubitQuestDialog.cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: QubitQuestDialog.borderSoftColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  fullSolution,
                  style: const TextStyle(
                    color: Color(0xFFD6E3F8),
                    fontSize: 13,
                    height: 1.42,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            crossFadeState: _showFullSolution
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 180),
          ),
        ],
      ],
    );
  }
}

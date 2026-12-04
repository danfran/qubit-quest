import 'package:flutter/material.dart';
import 'package:quantumquiz/models/qq_levels.dart';
import 'package:quantumquiz/widgets/qubit_quest_dialog.dart';

/// Where the learner goes after acknowledging the completed Journey.
enum JourneyCompleteDestination { mastery, notebook, composer, journey }

/// Chapter and lesson totals of the Journey, from the curriculum itself.
({int chapters, int lessons}) journeyCurriculumTotals() => (
      chapters: journeyChapters.length,
      lessons: journeyChapters.fold<int>(
          0, (total, chapter) => total + chapter.to - chapter.from + 1),
    );

/// The one-time acknowledgement shown when the last remaining Journey
/// lesson is completed (v2.6 M12D, M12C-N10). Shared by the native app and
/// the web workspace; each host decides what the chosen destination opens.
/// System Back and "Back to Journey" both return null/[journey].
Future<JourneyCompleteDestination?> showJourneyCompleteAcknowledgement(
  BuildContext context,
) {
  return showDialog<JourneyCompleteDestination>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const JourneyCompleteDialog(),
  );
}

class JourneyCompleteDialog extends StatelessWidget {
  const JourneyCompleteDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final totals = journeyCurriculumTotals();
    void go(JourneyCompleteDestination destination) =>
        Navigator.of(context).pop(destination);

    return QubitQuestDialog(
      key: const ValueKey('journey-complete-acknowledgement'),
      title: 'Learning Journey Complete',
      maxWidth: 560,
      actions: [
        QubitQuestDialogButton.primary(
          label: 'Back to Journey',
          onPressed: () => go(JourneyCompleteDestination.journey),
          // Keyboard focus starts inside the modal on its safe default:
          // an immediate Enter keeps the learner on the Journey
          // (v2.6 M12F, M12E-F01).
          autofocus: true,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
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
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.workspace_premium_outlined,
                    color: QubitQuestDialog.cyan,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'You have completed all ${totals.chapters} chapters '
                      'and ${totals.lessons} lessons of the Qubit Quest '
                      'Learning Journey.',
                      key: const ValueKey('journey-complete-totals'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.35,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'You have explored quantum states, transformations, '
            'superposition, interference, entanglement, amplitude '
            'amplification and conditional quantum logic.',
            style: _bodyStyle,
          ),
          const SizedBox(height: 8),
          const Text(
            'Your Journey remains available for review. Continue exploring '
            'and applying what you have learned.',
            style: _bodyStyle,
          ),
          const SizedBox(height: 14),
          _DestinationRow(
            key: const ValueKey('journey-complete-mastery'),
            icon: Icons.emoji_events_outlined,
            label: 'Mastery Challenges',
            detail: 'Apply what you learned',
            onTap: () => go(JourneyCompleteDestination.mastery),
          ),
          const SizedBox(height: 8),
          _DestinationRow(
            key: const ValueKey('journey-complete-notebook'),
            icon: Icons.menu_book_outlined,
            label: 'Quantum Notebook',
            detail: 'Review your discoveries',
            onTap: () => go(JourneyCompleteDestination.notebook),
          ),
          const SizedBox(height: 8),
          _DestinationRow(
            key: const ValueKey('journey-complete-composer'),
            icon: Icons.account_tree_outlined,
            label: 'Sandbox Composer',
            detail: 'Build your own circuits',
            onTap: () => go(JourneyCompleteDestination.composer),
          ),
        ],
      ),
    );
  }

  static const _bodyStyle = TextStyle(
    color: Color(0xFFD6E3F8),
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w600,
  );
}

class _DestinationRow extends StatefulWidget {
  const _DestinationRow({
    super.key,
    required this.icon,
    required this.label,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String detail;
  final VoidCallback onTap;

  @override
  State<_DestinationRow> createState() => _DestinationRowState();
}

/// One destination: a single accessible button (v2.6 M12F, M12E-F01).
///
/// The row used to wrap its InkWell in `Semantics(excludeSemantics: true)`
/// without an `onTap`, which removed the InkWell's tap and focus actions from
/// the semantics tree: screen readers announced a button that did nothing.
/// [MergeSemantics] now folds the InkWell's own tap action and focusability
/// into one node labelled "Mastery Challenges. Apply what you learned", so
/// pointer, touch, semantic activation and Enter/Space all reach the same
/// [onTap]. The visible text is excluded only to avoid a doubled label.
class _DestinationRowState extends State<_DestinationRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final detail = widget.detail;
    final icon = widget.icon;
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: '$label. $detail',
        child: Material(
          color: QubitQuestDialog.cardColor,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: (focused) => setState(() => _focused = focused),
            borderRadius: BorderRadius.circular(12),
            child: ExcludeSemantics(
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  // A visible keyboard focus ring; the theme's default InkWell
                  // focus tint is nearly invisible on this dark surface.
                  border: Border.all(
                    color: _focused
                        ? QubitQuestDialog.cyan
                        : QubitQuestDialog.borderSoftColor,
                    width: _focused ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, color: QubitQuestDialog.cyan, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            detail,
                            style: const TextStyle(
                              color: QubitQuestDialog.mutedText,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        color: QubitQuestDialog.mutedText, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

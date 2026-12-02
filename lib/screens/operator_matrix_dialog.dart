import 'package:flutter/material.dart';
import 'package:quantumquiz/widgets/qubit_quest_dialog.dart';

/// The circuit's overall operator as a complete, scrollable matrix.
///
/// v2.6 M12D (M12C-N02): the matrix used to be typeset by a web view inside
/// a fixed-width box. For five qubits the 32 × 32 MathJax matrix was wider
/// than that box, so columns 28–31 and the closing bracket were silently
/// cut off, and on a landscape phone the matrix box was taller than the
/// dialog, hiding the last row behind a second scroll. The matrix is now
/// laid out natively: every column takes the width of its widest entry, so
/// the scroll extent is exactly the matrix, and the box always fits inside
/// the dialog. Rows and columns carry their basis labels, so the ends of
/// the matrix are identifiable.
class OperatorMatrixDialog extends StatefulWidget {
  const OperatorMatrixDialog({
    super.key,
    required int numQubits,
    required this.entries,
  }) : _numQubits = numQubits;

  final int _numQubits;

  /// Formatted entries, `entries[row][column]`, 2ⁿ × 2ⁿ.
  final List<List<String>> entries;

  /// Space kept after the last row and column so the always-visible
  /// scrollbars never cover an entry at the scroll ends.
  static const double scrollbarClearance = 14;

  @override
  State<StatefulWidget> createState() => _OperatorMatrixDialogState();
}

class _OperatorMatrixDialogState extends State<OperatorMatrixDialog> {
  final ScrollController _horizontal = ScrollController();
  final ScrollController _vertical = ScrollController();

  @override
  void dispose() {
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  /// Basis label of index [i], written |q(n-1) … q0⟩ like the state panels.
  String _basis(int i) =>
      '|${i.toRadixString(2).padLeft(widget._numQubits, '0')}⟩';

  String _display(String entry) => entry.replaceAll('-', '−');

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    // The box takes the height the dialog leaves under its title and above
    // Close (never more than 62% of the screen), so neither the last row
    // nor Close needs an outer scroll.
    final double boxMaxHeight = screen.height * 0.62;
    final int dimension = widget.entries.length;

    return QubitQuestDialog(
      title: 'Overall Operator Matrix',
      titleAlign: TextAlign.center,
      maxWidth: 760,
      scrollableBody: false,
      actions: [
        QubitQuestDialogButton.primary(
          label: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // On very short screens (a landscape phone at large text) the
          // matrix gets the height; the row and column basis labels still
          // identify every entry.
          if (screen.height >= 480) ...[
            Text(
              '$dimension × $dimension · row = output, column = input '
              '(order |q${widget._numQubits - 1}…q0⟩)'
              '${dimension > 4 ? ' · scroll to see every entry' : ''}',
              key: const ValueKey('operator-matrix-caption'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: QubitQuestDialog.mutedText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: boxMaxHeight),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: QubitQuestDialog.innerColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: QubitQuestDialog.borderColor),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  // Both scrollbars sit on the visible box edges: the outer
                  // one follows the vertical scroll (depth 0), the inner one
                  // the horizontal scroll nested inside it (depth 1).
                  child: Scrollbar(
                    controller: _vertical,
                    thumbVisibility: true,
                    child: Scrollbar(
                      controller: _horizontal,
                      thumbVisibility: true,
                      notificationPredicate: (n) => n.depth == 1,
                      child: SingleChildScrollView(
                        key: const ValueKey('operator-matrix-vertical-scroll'),
                        controller: _vertical,
                        child: SingleChildScrollView(
                          key: const ValueKey(
                              'operator-matrix-horizontal-scroll'),
                          controller: _horizontal,
                          scrollDirection: Axis.horizontal,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              10,
                              10,
                              10 + OperatorMatrixDialog.scrollbarClearance,
                              10 + OperatorMatrixDialog.scrollbarClearance,
                            ),
                            child: _buildMatrix(dimension),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatrix(int dimension) {
    const entryStyle = TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    const labelStyle = TextStyle(
      color: QubitQuestDialog.mutedText,
      fontSize: 11,
      fontWeight: FontWeight.w700,
    );
    const cellPadding = EdgeInsets.symmetric(horizontal: 9, vertical: 6);

    Widget label(String text, {Key? key}) => Padding(
          padding: cellPadding,
          child: Text(text, key: key, style: labelStyle, softWrap: false),
        );

    Widget bracket(bool left, int row) => TableCell(
          verticalAlignment: TableCellVerticalAlignment.fill,
          child: row < 0
              ? const SizedBox(width: 10)
              : SizedBox(
                  key: row == 0
                      ? ValueKey(left
                          ? 'operator-matrix-open-bracket'
                          : 'operator-matrix-close-bracket')
                      : null,
                  width: 10,
                  child: CustomPaint(
                    painter: _BracketPainter(
                      left: left,
                      top: row == 0,
                      bottom: row == dimension - 1,
                    ),
                  ),
                ),
        );

    // One table holds the row labels, both delimiters and every entry, so
    // labels and entries share row heights and column widths exactly.
    return Semantics(
      label: 'Operator matrix, $dimension by $dimension. Scroll to read '
          'every entry; rows are outputs and columns are inputs.',
      child: Table(
        key: const ValueKey('operator-matrix-table'),
        defaultColumnWidth: const IntrinsicColumnWidth(),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(children: [
            label(''),
            bracket(true, -1),
            for (var c = 0; c < dimension; c++)
              Center(
                child: label(_basis(c),
                    key: ValueKey('operator-matrix-column-$c')),
              ),
            bracket(false, -1),
          ]),
          for (var r = 0; r < dimension; r++)
            TableRow(children: [
              label(_basis(r), key: ValueKey('operator-matrix-row-$r')),
              bracket(true, r),
              for (var c = 0; c < dimension; c++)
                Padding(
                  padding: cellPadding,
                  child: Text(
                    _display(widget.entries[r][c]),
                    key: ValueKey('operator-matrix-entry-$r-$c'),
                    textAlign: TextAlign.center,
                    style: entryStyle,
                    softWrap: false,
                  ),
                ),
              bracket(false, r),
            ]),
        ],
      ),
    );
  }
}

/// One row's segment of a round matrix delimiter; the first and last
/// entry rows carry the curls, so the bracket spans exactly the entries.
class _BracketPainter extends CustomPainter {
  _BracketPainter({
    required this.left,
    required this.top,
    required this.bottom,
  });

  final bool left;
  final bool top;
  final bool bottom;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white70
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final double outer = left ? size.width - 1 : 1;
    final double inner = left ? 3 : size.width - 3;
    const double curl = 8;
    final path = Path();
    if (top) {
      path
        ..moveTo(outer, 2)
        ..quadraticBezierTo(inner, 2, inner, 2 + curl);
    } else {
      path.moveTo(inner, 0);
    }
    if (bottom) {
      path
        ..lineTo(inner, size.height - 2 - curl)
        ..quadraticBezierTo(inner, size.height - 2, outer, size.height - 2);
    } else {
      path.lineTo(inner, size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_BracketPainter oldDelegate) =>
      oldDelegate.left != left ||
      oldDelegate.top != top ||
      oldDelegate.bottom != bottom;
}

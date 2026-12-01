// v2.6 M12B (M12A-D01): MathJax draws \overline inside a nested <svg>
// viewport, which flutter_svg does not render, so Mastery 45 showed
// q₃ ↦ q₃ ⊕ (q₀·q₂·q₄) without the bar. These tests rasterise the real
// MathJax output (fixtures captured from the bundled flutter_tex MathJax)
// through LatexSvgPicture and look for the bar's pixels.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/widgets/latex_text.dart';

String _fixture(String name) =>
    File('test/fixtures/mathjax/$name.svg').readAsStringSync();

class _Raster {
  _Raster(this.width, this.height, this.bytes);
  final int width, height;
  final ByteData bytes;
  bool ink(int x, int y) => bytes.getUint8((y * width + x) * 4 + 3) > 100;
  int rowInk(int y) =>
      [for (var x = 0; x < width; x++) ink(x, y)].where((v) => v).length;
}

Future<_Raster> _render(WidgetTester tester, String svg, double height) async {
  final key = GlobalKey();
  await tester.pumpWidget(Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: key,
        child: LatexSvgPicture(
            svg: svg, logicalHeight: height, color: Colors.black),
      ),
    ),
  ));
  await tester.runAsync(() => Future<void>.delayed(
      const Duration(milliseconds: 300)));
  await tester.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = (await tester.runAsync(() => boundary.toImage()))!;
  final data = (await tester.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.rawRgba)))!;
  return _Raster(image.width, image.height, data);
}

void main() {
  test('Mastery 45 still authors the negated control', () {
    // The renderer is fixed rather than the content: the authored condition
    // keeps its \overline (the fixture below is its MathJax output).
    final source = File('lib/models/mastery_2_presentation.dart')
        .readAsStringSync();
    expect(source, contains(r'q_0\cdot q_2\cdot\overline{q_4}'));
  });

  test('SVG without nested viewports is passed through unchanged', () {
    for (final name in ['plain', 'frac', 'oneplus']) {
      final svg = _fixture(name);
      expect(flattenNestedSvgViewports(svg), svg, reason: name);
    }
  });

  test('nested viewports become clipped groups', () {
    final flat = flattenNestedSvgViewports(_fixture('m45'));
    expect('<svg'.allMatches(flat).length, 1);
    expect(flat, contains('<clipPath id="qq-flat-viewport-0">'));
    expect(flat, contains('-TEX-S4-2013" transform="scale(2.648,1)"'));
  });

  testWidgets('the overline is drawn above q₄', (tester) async {
    final r = await _render(tester, _fixture('overline'), 120);
    final inked = [
      for (var y = 0; y < r.height; y++)
        if (r.rowInk(y) > 0) y
    ];
    // Two ink bands: a thin, wide bar, an empty gap, then q₄. Without the
    // bar there is a single band.
    final top = inked.first;
    var barEnd = top;
    while (inked.contains(barEnd + 1)) {
      barEnd++;
    }
    expect(inked.where((y) => y > barEnd + 1), isNotEmpty,
        reason: 'overline bar missing: only one ink band');
    expect(barEnd - top, lessThan(r.height * .15));
    expect(r.rowInk(top + (barEnd - top) ~/ 2), greaterThan(r.width * .6));
  });

  testWidgets('the Mastery 45 bar covers q₄ only', (tester) async {
    final r = await _render(tester, _fixture('m45'), 60);
    int col(double units) => (units / 10107.7 * r.width).round();
    // MathJax layout (viewBox units, width 10107.7): the "·" before q₄ ends
    // near 8470, the barred q₄ (mover) spans 8767.1–9649.7, and the bar is
    // above q's x-height, where only q₄'s bar and the tall parentheses ink.
    final qLeft = col(8767.1), qRight = col(9649.7);
    // Bar rows: rows inked inside q₄'s columns above q's top.
    final qTop = [
      for (var y = 0; y < r.height; y++)
        for (var x = qLeft; x < qRight; x++)
          if (r.ink(x, y)) y
    ];
    expect(qTop, isNotEmpty);
    final barRow = qTop.first + 1;
    final barColumns = [
      for (var x = qLeft - 3; x <= qRight + 3; x++)
        if (r.ink(x, barRow)) x
    ];
    expect(barColumns.length, greaterThan((qRight - qLeft) * .7),
        reason: 'overline bar missing above q₄');
    // Clipped to its viewport: unclipped, the stretched glyph starts ≈220
    // units left of q₄, over the gap after the preceding "·".
    for (var x = col(8520); x < col(8740); x++) {
      expect(r.ink(x, barRow), isFalse, reason: 'bar leaks left at $x');
    }
  });
}

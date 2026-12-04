import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_tex/flutter_tex.dart';
import 'package:quantumquiz/utils/math_speech.dart';

/// Renders a mixed text + LaTeX string correctly.
///
/// The [flutter_tex] `TeXWidget` has a bug where it concatenates delimiter
/// regexes without the `|` alternation operator, so no formulas are ever
/// extracted and everything renders as plain text.
///
/// This widget uses the correct alternation regex and feeds each formula
/// directly to [TeX2SVG].
///
/// Supported delimiters:
///   inline  → \( ... \)  or  $ ... $
///   display → \[ ... \]  or  $$ ... $$
class LatexText extends StatelessWidget {
  final String math;

  /// Opt-in MathJax em sizing; null preserves the existing height contract.
  final double? mathFontSize;
  final TextStyle? textStyle;
  final Color? inlineMathColor;

  /// Height for inline math glyphs (should match the surrounding font size).
  final double inlineMathHeight;

  /// Height for display (block) math glyphs.
  final double displayMathHeight;

  /// Optional lower scale bound for display mathematics. When an unbreakable
  /// expression would become smaller, it receives a local horizontal fallback
  /// rather than silently becoming footnote-sized.
  final double minimumDisplayMathScale;

  /// Keeps plain-text kets and bras such as `|q1 q0⟩` on one line (v2.6
  /// M12D, M12C-N07). Only prose segments change; spoken semantics use the
  /// original text. On by default since v2.6 M12F (N07R): every authored
  /// prose path through this shared renderer gets the rule, instead of each
  /// caller having to opt in.
  final bool keepKetsTogether;

  const LatexText({
    super.key,
    required this.math,
    this.textStyle,
    this.mathFontSize,
    this.inlineMathColor,
    this.inlineMathHeight = 16.0,
    this.displayMathHeight = 24.0,
    this.minimumDisplayMathScale = 0,
    this.keepKetsTogether = true,
  });

  // ── Regex with correct alternation ────────────────────────────────────────
  static final RegExp _latexRegex = RegExp(
    r'(\$\$(.*?)\$\$)|(\\\[(.*?)\\\])|(\$(.*?)\$)|(\\\((.*?)\\\))',
    dotAll: true,
  );

  List<_Segment> _parse(String input) {
    final segments = <_Segment>[];
    int lastEnd = 0;

    for (final match in _latexRegex.allMatches(input)) {
      if (match.start > lastEnd) {
        final txt = input.substring(lastEnd, match.start);
        if (txt.isNotEmpty) segments.add(_Segment.text(txt));
      }

      // Group indices with alternation:
      // 2 = $$...$$, 4 = \[...\], 6 = $...$, 8 = \(...\)
      final displayDollar = match.group(2);
      final displayBracket = match.group(4);
      final inlineDollar = match.group(6);
      final inlineBracket = match.group(8);

      final formula = displayDollar ??
          displayBracket ??
          inlineDollar ??
          inlineBracket ??
          '';
      final isDisplay = displayDollar != null || displayBracket != null;

      if (formula.isNotEmpty) {
        segments.add(_Segment.math(formula.trim(), isDisplay: isDisplay));
      }

      lastEnd = match.end;
    }

    if (lastEnd < input.length) {
      final remaining = input.substring(lastEnd);
      if (remaining.isNotEmpty) segments.add(_Segment.text(remaining));
    }

    return segments;
  }

  @override
  Widget build(BuildContext context) {
    final defaultStyle = DefaultTextStyle.of(context).style;
    final effectiveStyle = defaultStyle.merge(textStyle);
    final color = effectiveStyle.color ?? Colors.white;
    final inlineColor = inlineMathColor ?? color;

    final segments = _parse(math);

    final List<Widget> rows = [];
    final List<InlineSpan> currentSpans = [];

    void flushSpans() {
      if (currentSpans.isNotEmpty) {
        rows.add(RichText(
          text: TextSpan(children: List.of(currentSpans)),
        ));
        currentSpans.clear();
      }
    }

    for (final seg in segments) {
      if (seg.isText) {
        currentSpans.add(TextSpan(
            text: keepKetsTogether
                ? keepPlainKetsTogether(seg.content)
                : seg.content,
            // Assistive technology reads the authored words, not the
            // joiner characters that keep a ket together.
            semanticsLabel: seg.content,
            style: effectiveStyle));
      } else if (seg.isDisplay) {
        flushSpans();
        rows.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: TeX2SVG(
            math: _mathJaxSource(seg),
            formulaWidgetBuilder: (ctx, svg) => LatexSvgPicture(
              svg: svg,
              mathFontSize: mathFontSize,
              logicalHeight: displayMathHeight,
              color: color,
              minimumScale: minimumDisplayMathScale,
            ),
          ),
        ));
      } else {
        // Inline math — embed as a WidgetSpan inside the RichText
        currentSpans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: TeX2SVG(
            math: _mathJaxSource(seg),
            formulaWidgetBuilder: (ctx, svg) => LatexSvgPicture(
              svg: svg,
              mathFontSize: mathFontSize,
              logicalHeight: inlineMathHeight,
              color: inlineColor,
            ),
          ),
        ));
      }
    }

    flushSpans();

    final content = rows.length == 1
        ? rows.first
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: rows,
          );
    // Rendered formulas are pictures: give assistive technology the whole
    // passage in words, never raw TeX or silence (v2.6 M12B, M12A-D08).
    if (!segments.any((segment) => !segment.isText)) return content;
    return Semantics(
      container: true,
      label: mixedTextSpeech(math),
      excludeSemantics: true,
      child: content,
    );
  }

  // flutter_tex calls MathJax's convert() without forwarding delimiter mode;
  // bare input therefore defaults to display style. Preserve the parsed TeX
  // semantics explicitly when the delimiters themselves are removed.
  String _mathJaxSource(_Segment segment) {
    final style = segment.isDisplay ? r'\displaystyle' : r'\textstyle';
    return '$style{${unaryKetSigns(segment.content)}}';
  }

  /// A sign that opens a ket label (`|-i\rangle`, `|+\rangle`) is unary.
  /// TeX treats `-` between `|` and `i` as a binary operator and typesets
  /// "| − i⟩"; bracing it gives the intended |−i⟩ (v2.6 M12B, M12A-D12).
  /// Authored content is unchanged.
  static String unaryKetSigns(String tex) => tex.replaceAllMapped(
      RegExp(r'(\||\\lvert\s*)([-+])(?=\s*[A-Za-z0-9])'),
      (m) => '${m[1]}{${m[2]}}');
}

/// A plain-text ket or bra never breaks across lines (v2.6 M12D, M12C-N07;
/// bras since M12F, N07R): a word joiner follows a ket's opening bar and
/// spaces inside a label do not break, so "|q1 q0⟩" cannot become "|" /
/// "q1 q0⟩" and "⟨q1 q0|" stays whole. The token moves to the next line as a
/// unit; prose around it still wraps normally. Same rule as the Notebook
/// prose fix (M12B, M12A-D12). Absolute values such as `|a|²` are untouched.
String keepPlainKetsTogether(String text) => text
    .replaceAllMapped(
      // Idempotent: a ket that already carries its joiner is left alone.
      RegExp('\\|\u2060?([^|⟩\\n\u2060][^|⟩\\n]{0,23})⟩'),
      (m) => '|\u2060${m[1]!.replaceAll(' ', '\u00A0')}⟩',
    )
    .replaceAllMapped(
      RegExp(r'⟨([^⟨|⟩\n]{1,24})\|'),
      (m) => '⟨${m[1]!.replaceAll(' ', '\u00A0')}|',
    );

/// Authored prose that may contain delimited math (v2.6 M12B, M12A-D04).
///
/// Plain prose stays an ordinary [Text]; a string with `\( … \)`,
/// `\[ … \]` or `$ … $` segments is typeset by [LatexText] (with a spoken
/// semantics label) instead of showing its TeX source.
class MathAwareText extends StatelessWidget {
  const MathAwareText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (!containsDelimitedMath(text)) {
      return Text(keepPlainKetsTogether(text),
          style: style, semanticsLabel: text);
    }
    final size = style.fontSize ?? 14;
    return LatexText(
      math: text,
      // LatexText's prose RichText does not apply the system text scale;
      // the formulas do. Scale the prose here so both grow together
      // (v2.6 M12D, M12C-N05).
      textStyle: style.copyWith(
        fontSize: MediaQuery.textScalerOf(context).scale(size),
      ),
      inlineMathColor: style.color,
      // Formulas are sized in MathJax em units at the prose size, so a
      // fraction keeps legible digits and every formula shares one glyph
      // size, instead of each being squeezed to one line height
      // (v2.6 M12D, M12C-N05/N06). A ket is 1 em tall: unchanged.
      mathFontSize: size,
      inlineMathHeight: size + 1,
      displayMathHeight: size * 1.6,
      minimumDisplayMathScale: .7,
      keepKetsTogether: true,
    );
  }
}

/// Renders MathJax SVG output inside an explicit logical-height contract.
///
/// MathJax emits paths in an intrinsic SVG viewBox, not Flutter text glyphs.
/// This tight, clipped viewport makes [logicalHeight] an actual paint bound
/// rather than only a preferred picture dimension. It also follows Flutter's
/// accessibility text scale just like the surrounding text.
class LatexSvgPicture extends StatelessWidget {
  const LatexSvgPicture({
    super.key,
    required this.svg,
    required this.logicalHeight,
    required this.color,
    this.minimumScale = 0,
    this.mathFontSize,
  });

  final String svg;
  final double logicalHeight;
  final Color color;
  final double minimumScale;
  final double? mathFontSize;

  @override
  Widget build(BuildContext context) {
    final svg = flattenNestedSvgViewports(this.svg);
    final viewBox = RegExp(
      r'''viewBox=["']\s*[-\d.]+\s+[-\d.]+\s+([\d.]+)\s+([\d.]+)\s*["']''',
    ).firstMatch(svg);
    final intrinsicWidth = double.tryParse(viewBox?.group(1) ?? '');
    final intrinsicHeight = double.tryParse(viewBox?.group(2) ?? '');
    // MathJax SVG viewBox coordinates use 1000 units per em. Preserve that
    // scale instead of squeezing every expression into the same total height.
    // Fractions/matrices get more height; ordinary glyphs keep the same size.
    final emHeight = mathFontSize != null && intrinsicHeight != null
        ? intrinsicHeight / 1000 * mathFontSize!
        : logicalHeight;
    final resolvedHeight = MediaQuery.textScalerOf(context).scale(emHeight);

    Widget picture(double height, {double? width}) => SizedBox(
          width: width,
          height: height,
          child: ClipRect(
            child: SvgPicture.string(
              svg,
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              width: width,
              height: height,
              fit: BoxFit.contain,
            ),
          ),
        );

    if (minimumScale <= 0 ||
        intrinsicWidth == null ||
        intrinsicHeight == null ||
        intrinsicHeight <= 0) {
      return picture(resolvedHeight);
    }

    final aspectRatio = intrinsicWidth / intrinsicHeight;
    final idealWidth = resolvedHeight * aspectRatio;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth ||
            idealWidth <= constraints.maxWidth) {
          return picture(resolvedHeight, width: idealWidth);
        }
        final availableScale = constraints.maxWidth / idealWidth;
        if (availableScale >= minimumScale) {
          final fittedHeight = resolvedHeight * availableScale;
          return picture(fittedHeight, width: constraints.maxWidth);
        }

        final fallbackHeight = resolvedHeight * minimumScale;
        final fallbackWidth = idealWidth * minimumScale;
        return SizedBox(
          key: const ValueKey('latex-readable-overflow-fallback'),
          width: constraints.maxWidth,
          height: fallbackHeight,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: picture(
              fallbackHeight,
              width: math.max(fallbackWidth, constraints.maxWidth),
            ),
          ),
        );
      },
    );
  }
}

/// Rewrites every nested `<svg x y width height viewBox>` viewport as an
/// equivalent `<g>`: a translation, a clip to the viewport and the
/// viewBox-to-viewport transform (default `xMidYMid meet`).
///
/// MathJax draws stretchy horizontal constructs (`\overline`,
/// `\underline`, wide accents, extensible arrows) inside such nested
/// viewports, and flutter_svg does not render nested `<svg>` elements, so
/// those marks silently disappeared: Mastery 45 showed q₄ instead of q̄₄
/// (v2.6 M12A-D01). Fraction bars are `<rect>`s and were never affected.
String flattenNestedSvgViewports(String svg) {
  final open = svg.indexOf('<svg');
  if (open < 0) return svg;
  final rootEnd = svg.indexOf('>', open);
  if (rootEnd < 0 || !svg.contains('<svg', rootEnd)) return svg;
  final nested = RegExp(r'<svg\b([^>]*)>((?:(?!<svg\b)[\s\S])*?)</svg>');
  final clips = StringBuffer();
  var counter = 0;
  String attribute(String attributes, String name) =>
      RegExp('(?:^|\\s)$name="([^"]*)"').firstMatch(attributes)?.group(1) ??
      '';
  double number(String attributes, String name) =>
      double.tryParse(attribute(attributes, name)) ?? 0;

  var head = svg.substring(0, rootEnd + 1);
  var body = svg.substring(rootEnd + 1);
  // Innermost first, so a viewport inside a viewport is handled too.
  while (nested.hasMatch(body)) {
    body = body.replaceFirstMapped(nested, (match) {
      final attributes = match.group(1)!;
      final x = number(attributes, 'x'), y = number(attributes, 'y');
      final width = number(attributes, 'width');
      final height = number(attributes, 'height');
      final box = attribute(attributes, 'viewBox')
          .trim()
          .split(RegExp(r'[\s,]+'))
          .map(double.tryParse)
          .toList();
      final id = 'qq-flat-viewport-${counter++}';
      clips.write('<clipPath id="$id"><rect x="0" y="0" width="$width" '
          'height="$height"></rect></clipPath>');
      var inner = '<g>${match.group(2)}</g>';
      if (box.length == 4 &&
          box.every((v) => v != null) &&
          box[2]! > 0 &&
          box[3]! > 0) {
        final scale = math.min(width / box[2]!, height / box[3]!);
        final dx = (width - box[2]! * scale) / 2 - box[0]! * scale;
        final dy = (height - box[3]! * scale) / 2 - box[1]! * scale;
        inner = '<g transform="translate($dx,$dy) scale($scale)">'
            '${match.group(2)}</g>';
      }
      return '<g transform="translate($x,$y)">'
          '<g clip-path="url(#$id)">$inner</g></g>';
    });
  }
  if (clips.isEmpty) return svg;
  final defs = body.indexOf('<defs>');
  if (defs >= 0) {
    body = body.replaceRange(defs, defs + 6, '<defs>$clips');
  } else {
    head = '$head<defs>$clips</defs>';
  }
  return '$head$body';
}

// ── Internal helpers ──────────────────────────────────────────────────────────

class _Segment {
  final String content;
  final bool isText;
  final bool isDisplay;

  const _Segment.text(String c)
      : content = c,
        isText = true,
        isDisplay = false;

  const _Segment.math(String c, {required bool isDisplay})
      : content = c,
        isText = false,
        isDisplay = isDisplay;
}

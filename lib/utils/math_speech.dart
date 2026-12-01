/// Plain-language descriptions of authored TeX for assistive technology
/// (v2.6 M12B, M12A-D08).
///
/// MathJax output is a picture, so a screen reader announced nothing for it
/// ("Transform | into | ."). [mathSpeech] turns one TeX expression into
/// words that keep every mathematically important distinction: signs
/// ("minus"), imaginary coefficients ("i"), kets ("ket 0 1"), fractions
/// ("1 over square root of 2"), exponents ("to the power"), negation
/// ("not q 4") and arrows. [mixedTextSpeech] does the same for prose with
/// `\( … \)` / `\[ … \]` / `$ … $` segments, as rendered by `LatexText`.
library;

final RegExp _mathSegments = RegExp(
  r'(\$\$(.*?)\$\$)|(\\\[(.*?)\\\])|(\$(.*?)\$)|(\\\((.*?)\\\))',
  dotAll: true,
);

/// Whether [text] contains a delimited math segment.
bool containsDelimitedMath(String text) => _mathSegments.hasMatch(text);

/// [text] with every delimited math segment replaced by [mathSpeech].
String mixedTextSpeech(String text) {
  final spoken = text.replaceAllMapped(_mathSegments, (m) {
    final tex = m.group(2) ?? m.group(4) ?? m.group(6) ?? m.group(8) ?? '';
    return ' ${mathSpeech(tex)} ';
  });
  return _tidy(spoken);
}

const _words = <String, String>{
  'rightarrow': ' maps to ',
  'to': ' maps to ',
  'mapsto': ' maps to ',
  'oplus': ' XOR ',
  'otimes': ' tensor ',
  'cdot': ' times ',
  'times': ' times ',
  'pm': ' plus or minus ',
  'mp': ' minus or plus ',
  'dagger': ' dagger ',
  'prime': ' prime ',
  'cdots': ' and so on ',
  'ldots': ' and so on ',
  'dots': ' and so on ',
  'approx': ' approximately ',
  'neq': ' not equal to ',
  'ne': ' not equal to ',
  'le': ' less than or equal to ',
  'leq': ' less than or equal to ',
  'ge': ' greater than or equal to ',
  'geq': ' greater than or equal to ',
  'in': ' in ',
  'sum': ' sum ',
  'lnot': ' not ',
  'neg': ' not ',
  'pi': ' pi ',
  'theta': ' theta ',
  'phi': ' phi ',
  'varphi': ' phi ',
  'Phi': ' capital phi ',
  'psi': ' psi ',
  'Psi': ' capital psi ',
  'alpha': ' alpha ',
  'beta': ' beta ',
  'gamma': ' gamma ',
  'mu': ' mu ',
  'cos': ' cos ',
  'sin': ' sin ',
  'infty': ' infinity ',
};

/// Words for one TeX expression (without delimiters).
String mathSpeech(String tex) {
  var s = tex;
  // Structural commands with arguments, innermost first.
  String group(String name, String Function(List<String>) render,
      {int args = 1}) {
    final pattern = RegExp(
        '\\\\$name\\s*${List.filled(args, r'\{([^{}]*)\}').join(r'\s*')}');
    var previous = '';
    while (previous != s) {
      previous = s;
      s = s.replaceAllMapped(
          pattern, (m) => render([for (var i = 1; i <= args; i++) m[i]!]));
    }
    return s;
  }

  for (var pass = 0; pass < 4; pass++) {
    group('(?:mathrm|text|operatorname|mathbf|mathit)', (a) => ' ${a[0]} ');
    group('sqrt', (a) => ' square root of ${a[0]} ');
    group('(?:d|t)?frac', (a) => ' ${a[0]} over ${a[1]} ', args: 2);
    group('(?:overline|bar)', (a) => ' not ${a[0]} ');
    group('hat', (a) => ' ${a[0]} hat ');
  }
  // Matrices: rows separated by \\, entries by &.
  s = s.replaceAllMapped(
      RegExp(r'\\begin\{[pb]?matrix\}([\s\S]*?)\\end\{[pb]?matrix\}'), (m) {
    final rows = m[1]!
        .split(r'\\')
        .map((r) => r.split('&').map((e) => e.trim()).join(', '))
        .where((r) => r.isNotEmpty)
        .toList();
    return ' matrix with rows ${rows.join('; ')} ';
  });
  // Bras and kets, including \lvert … \rangle and |…⟩ written in Unicode.
  s = s
      .replaceAll(r'\lvert', '|')
      .replaceAll(r'\rvert', '|')
      .replaceAll(r'\langle', '⟨')
      .replaceAll(r'\rangle', '⟩');
  s = s.replaceAllMapped(
      RegExp(r'\|([^|⟩⟨]*)⟩'), (m) => ' ket ${_spellKet(m[1]!)} ');
  s = s.replaceAllMapped(
      RegExp(r'⟨([^|⟩⟨]*)\|'), (m) => ' bra ${_spellKet(m[1]!)} ');
  // Sizing and spacing commands carry no meaning.
  s = s.replaceAll(RegExp(r'\\(?:big|Big|bigg|Bigg)[lr]?'), '');
  s = s.replaceAll(RegExp(r'\\(?:left|right)'), '');
  s = s.replaceAll(RegExp(r'\\(?:displaystyle|textstyle|quad|qquad)'), ' ');
  s = s.replaceAll(RegExp(r'\\[,;:! ]'), ' ');
  s = s.replaceAllMapped(
      RegExp(r'\\([a-zA-Z]+)'), (m) => _words[m[1]!] ?? ' ${m[1]} ');
  // Exponents and subscripts.
  s = s.replaceAllMapped(RegExp(r'\^\{([^{}]*)\}|\^(\S)'),
      (m) => ' to the power ${m[1] ?? m[2]} ');
  s = s.replaceAllMapped(
      RegExp(r'_\{([^{}]*)\}|_(\S)'), (m) => ' ${m[1] ?? m[2]} ');
  // Operators.
  s = s
      .replaceAll('√', ' square root of ')
      .replaceAll('−', ' minus ')
      .replaceAll('-', ' minus ')
      .replaceAll('+', ' plus ')
      .replaceAll('=', ' equals ')
      .replaceAll('·', ' times ')
      .replaceAll('⊕', ' XOR ')
      .replaceAll('⊗', ' tensor ')
      .replaceAll('→', ' maps to ')
      .replaceAll('↦', ' maps to ')
      .replaceAll('/', ' over ')
      .replaceAll(RegExp(r'[{}]'), ' ');
  return _tidy(s);
}

/// Labels like "01" are spoken digit by digit; names (ψ, +i) stay whole.
String _spellKet(String label) {
  final trimmed = label.trim();
  if (RegExp(r'^[01 ]+$').hasMatch(trimmed)) {
    return trimmed.replaceAll(' ', '').split('').join(' ');
  }
  return trimmed
      .replaceAll('+', 'plus ')
      .replaceAll('−', 'minus ')
      .replaceAll('-', 'minus ')
      .trim();
}

String _tidy(String s) => s
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAllMapped(RegExp(r'\s+([,.;:!?)])'), (m) => m[1]!)
    .replaceAll(RegExp(r'\(\s+'), '(')
    .trim();

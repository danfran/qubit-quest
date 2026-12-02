MathJax SVG output captured from the flutter_tex 5.1.10 bundle
(`lib/core/mathjax_core.js`, `mathJaxLiteDOM.teX2SVG(tex, 'teX')`) for the
v2.6 M12B math-rendering regression test (`test/v26_m12b_math_rendering_test.dart`).

| File | TeX |
|---|---|
| `m45.svg` | `\displaystyle{q_3\;\mapsto\;q_3\oplus\big(q_0\cdot q_2\cdot\overline{q_4}\big)}` (Mastery 45 condition) |
| `overline.svg` | `\textstyle{\overline{q_4}}` |
| `plain.svg` | `\textstyle{q_4}` |
| `frac.svg` | `\textstyle{\frac{1}{\sqrt{2}}}` |
| `oneplus.svg` | `\displaystyle{q_3\;\mapsto\;q_3\oplus\big[q_0\cdot q_2\cdot(1\oplus q_4)\big]}` (alternative notation, not used) |

Added for the v2.6 M12D inline-sizing regression test
(`test/v26_m12d_math_readability_test.dart`), same bundle and call:

| File | TeX |
|---|---|
| `l69_goal.svg` | `\textstyle{\frac{1}{\sqrt{8}}\big(\|0000\rangle+\dots+\|0110\rangle+\|1111\rangle\big)}` (Lesson 69 goal) |
| `ket.svg` | `\textstyle{\|0\rangle}` |
| `sdag.svg` | `\textstyle{S^\dagger = ZS}` (Mastery 44 intro) |
| `cys_inverse.svg` | `\textstyle{(CY\,S)^{-1} = S^\dagger CY^\dagger}` (Mastery 44 intro) |

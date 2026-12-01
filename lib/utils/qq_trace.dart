import 'package:flutter/foundation.dart';

/// Development trace (v2.6 M12B, M12A-D09). Compiled out of release and
/// profile builds: the message closure is never evaluated there, so
/// circuit dumps and per-repaint traces cost nothing and never reach the
/// device log. Genuine error diagnostics keep using `debugPrint` or error
/// reporting directly.
void qqTrace(Object? Function() message) {
  if (kDebugMode) debugPrint('${message()}');
}

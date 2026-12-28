import 'dart:async';

import 'package:flutter/services.dart';

/// Safe haptic feedback helpers for tactile kids-app interactions (UX 6.4).
abstract final class HapticUtils {
  static void lightTap() {
    try {
      unawaited(HapticFeedback.lightImpact());
    } catch (_) {}
  }

  static void mediumPop() {
    try {
      unawaited(HapticFeedback.mediumImpact());
    } catch (_) {}
  }

  static void selectionTick() {
    try {
      unawaited(HapticFeedback.selectionClick());
    } catch (_) {}
  }
}

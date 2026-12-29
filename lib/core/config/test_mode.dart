import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_colors.dart';

/// Debug/profile-only unlock switch controlled strictly by
/// `--dart-define=TEST_UNLOCK=true`.
///
/// Compile-time release safety: [isTestUnlockEnabled] always returns `false`
/// when [kReleaseMode] is `true`.
abstract final class TestMode {
  static const bool _definedTestUnlock =
      bool.fromEnvironment('TEST_UNLOCK', defaultValue: false);

  static bool get isTestUnlockEnabled => !kReleaseMode && _definedTestUnlock;
}

/// Riverpod provider exposing test-unlock mode (never overridden in production).
final testUnlockProvider = Provider<bool>((ref) {
  return TestMode.isTestUnlockEnabled;
});

/// Small non-interactive `"TEST"` indicator shown while test-unlock mode is on.
class TestModeBadge extends StatelessWidget {
  const TestModeBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Semantics(
              label: 'Test mode active',
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.outline, width: 1.5),
                ),
                child: const Text(
                  'TEST',
                  style: TextStyle(
                    fontFamily: 'Andika',
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    letterSpacing: 0.8,
                    color: AppColors.surface,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

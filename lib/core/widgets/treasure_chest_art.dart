import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import 'svg_assets.dart';

/// Animated flat treasure chest built from the 6 shared-viewBox SVGs in
/// `assets/images/chest/` (`viewBox="76 228 238 370"`).
///
/// Timeline (seconds from tap, `totalDurationSeconds == 3.85`):
/// - `0.00–0.55`: `lock_key` slides up `translateY 114 → 0`, clipped above `y=522`
/// - `0.66–1.02`: key turns (`scaleX 1 → 0.4` around `x=195`)
/// - `1.05–1.23`: `padlock_shackle` pops up (`translateY -20`)
/// - `1.25–1.70`: padlock, shackle & clipped key swing (`-10°`, `dy +8`) then
///   fall (`translate(-86, 66)`, `76°` around `(195, 490)`) and stay on the ground
/// - `1.70–2.20`: chest shakes
/// - `2.20`: hide `chest_lid`, show `chest_open_back` behind `chest_base`,
///   squash, flat light rays, 1 ring, and 12 coins burst out
/// - `2.75`: `"+150"` badge pops
/// - `3.15–3.75`: 12 coins fly to [coinTargetOffset]
class TreasureChestArt extends StatelessWidget {
  const TreasureChestArt({
    super.key,
    required this.width,
    this.isOpeningOrOpen = false,
    this.elapsedSeconds = 0.0,
    this.idlePhase = 0.0,
    this.coinTargetOffset,
    this.rewardCoins = 150,
  });

  /// Logical width of the `238 × 370` viewBox canvas.
  final double width;

  /// `false` renders the closed wobbling chest with `lock_key` floating at `translateY 114`.
  final bool isOpeningOrOpen;

  /// Elapsed time in seconds along the `[0.0, totalDurationSeconds]` timeline.
  final double elapsedSeconds;

  /// Normalized `[0, 1]` phase for the occasional closed-state wobble and key bob.
  final double idlePhase;

  /// Destination of flying coins in this widget's local coordinates (top-left origin).
  final Offset? coinTargetOffset;

  final int rewardCoins;

  static const double viewBoxMinX = 76.0;
  static const double viewBoxMinY = 228.0;
  static const double viewBoxWidth = 238.0;
  static const double viewBoxHeight = 370.0;
  static const double totalDurationSeconds = 3.85;

  static const List<_CoinBurstSpec> _coinSpecs = [
    _CoinBurstSpec(-95, -135, 34, 0.00),
    _CoinBurstSpec(-68, -172, 30, 0.04),
    _CoinBurstSpec(-42, -195, 36, 0.02),
    _CoinBurstSpec(-18, -210, 32, 0.06),
    _CoinBurstSpec(8, -206, 36, 0.01),
    _CoinBurstSpec(34, -190, 32, 0.05),
    _CoinBurstSpec(62, -170, 34, 0.03),
    _CoinBurstSpec(92, -140, 30, 0.07),
    _CoinBurstSpec(-118, -82, 28, 0.08),
    _CoinBurstSpec(116, -78, 28, 0.09),
    _CoinBurstSpec(-52, -108, 30, 0.05),
    _CoinBurstSpec(54, -106, 30, 0.06),
  ];

  static double _seg(double t, double start, double end) =>
      ((t - start) / (end - start)).clamp(0.0, 1.0);

  static double _lerp(double a, double b, double p) => a + (b - a) * p;

  @override
  Widget build(BuildContext context) {
    final w = width;
    final h = w * (viewBoxHeight / viewBoxWidth);
    final s = w / viewBoxWidth;
    final t = isOpeningOrOpen
        ? elapsedSeconds.clamp(0.0, totalDurationSeconds)
        : 0.0;
    final isOpen = isOpeningOrOpen && t >= 2.20;

    // Occasional gentle wobble while closed.
    final idleAngle = _idleWobbleAngle(isOpeningOrOpen, idlePhase);
    final idleKeyBob = isOpeningOrOpen
        ? 0.0
        : math.sin(idlePhase * 2 * math.pi) * 4.0 * s;

    // Chest shake (1.70–2.20s).
    var shakeDx = 0.0;
    var shakeAngle = 0.0;
    if (isOpeningOrOpen && t >= 1.70 && t < 2.20) {
      final p = _seg(t, 1.70, 2.20);
      final damp = 1.0 - p * 0.2;
      shakeDx = math.sin(p * 10 * math.pi) * 7.0 * s * damp;
      shakeAngle = math.sin(p * 10 * math.pi) * 0.04 * damp;
    }

    // Chest squash on lid open (2.20–2.52s).
    var chestScaleX = 1.0;
    var chestScaleY = 1.0;
    if (isOpeningOrOpen && t >= 2.20 && t < 2.52) {
      final p = _seg(t, 2.20, 2.52);
      if (p < 0.35) {
        final q = p / 0.35;
        chestScaleX = _lerp(1.0, 1.12, q);
        chestScaleY = _lerp(1.0, 0.86, q);
      } else if (p < 0.72) {
        final q = (p - 0.35) / 0.37;
        chestScaleX = _lerp(1.12, 0.96, q);
        chestScaleY = _lerp(0.86, 1.06, q);
      } else {
        final q = (p - 0.72) / 0.28;
        chestScaleX = _lerp(0.96, 1.0, q);
        chestScaleY = _lerp(1.06, 1.0, q);
      }
    }

    // Key slide (0.00–0.55s) and turn (0.66–1.02s).
    final keyDy = isOpeningOrOpen
        ? _lerp(114.0, 0.0, Curves.easeOutCubic.transform(_seg(t, 0.0, 0.55))) * s
        : 114.0 * s + idleKeyBob;
    final keyScaleX = isOpeningOrOpen
        ? _lerp(1.0, 0.4, Curves.easeInOut.transform(_seg(t, 0.66, 1.02)))
        : 1.0;
    final keyPivotX = (195.0 - viewBoxMinX) * s;

    // Shackle pop (1.05–1.23s).
    final shackleDy = isOpeningOrOpen
        ? _lerp(0.0, -20.0, Curves.easeOutBack.transform(_seg(t, 1.05, 1.23))) * s
        : 0.0;

    // Padlock + shackle + clipped key swing & fall (1.25–1.70s).
    final padlockPivot = Offset(
      (195.0 - viewBoxMinX) * s,
      (490.0 - viewBoxMinY) * s,
    );
    var padlockTx = 0.0;
    var padlockTy = 0.0;
    var padlockDeg = 0.0;
    if (isOpeningOrOpen && t >= 1.25) {
      final u = _seg(t, 1.25, 1.70);
      if (u < 0.35) {
        final q = Curves.easeOut.transform(u / 0.35);
        padlockDeg = _lerp(0.0, -10.0, q);
        padlockTy = _lerp(0.0, 8.0, q);
      } else {
        final q = Curves.easeIn.transform((u - 0.35) / 0.65);
        padlockDeg = _lerp(-10.0, 76.0, q);
        padlockTx = _lerp(0.0, -86.0, q);
        padlockTy = _lerp(8.0, 66.0, q);
      }
    }
    final padlockMatrix = Matrix4.translationValues(
      padlockTx * s + padlockPivot.dx,
      padlockTy * s + padlockPivot.dy,
      0,
    )
      ..rotateZ(padlockDeg * math.pi / 180.0)
      ..translateByDouble(-padlockPivot.dx, -padlockPivot.dy, 0, 1);

    // Key transform (slide up, then scaleX around x=195).
    final keyMatrix = Matrix4.translationValues(keyPivotX, keyDy, 0)
      ..scaleByDouble(keyScaleX, 1.0, 1.0, 1.0)
      ..translateByDouble(-keyPivotX, 0, 0, 1);

    final clipTop = (522.0 - viewBoxMinY) * s;
    final burstOrigin = Offset(
      (195.0 - viewBoxMinX) * s,
      (405.0 - viewBoxMinY) * s,
    );
    final target = coinTargetOffset ?? Offset(burstOrigin.dx, -170.0 * s);

    // Light rays (2.20–3.25s) and single expanding ring (2.20–2.70s).
    final raysProgress = isOpen ? _seg(t, 2.20, 3.25) : 0.0;
    final ringProgress = isOpen ? _seg(t, 2.20, 2.70) : 0.0;

    // "+150" pop (2.75s+).
    final popVisible = isOpeningOrOpen && t >= 2.75;
    final popScale = popVisible
        ? Curves.elasticOut.transform(_seg(t, 2.75, 3.15))
        : 0.0;

    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topLeft,
        children: [
          // Flat light rays behind open chest (zero blur/glow).
          if (isOpen && raysProgress < 1.0)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _FlatRaysPainter(
                    origin: burstOrigin,
                    progress: raysProgress,
                    scale: s,
                  ),
                ),
              ),
            ),

          // Single flat expanding ring at lid open.
          if (isOpen && ringProgress < 1.0)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _FlatRingPainter(
                    origin: burstOrigin,
                    progress: ringProgress,
                    scale: s,
                  ),
                ),
              ),
            ),

          // Chest body group (wobbles when closed, shakes 1.7–2.2s, squashes at 2.2s).
          Transform.translate(
            offset: Offset(shakeDx, 0),
            child: Transform.rotate(
              angle: idleAngle + shakeAngle,
              alignment: Alignment.bottomCenter,
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(chestScaleX, chestScaleY, 1.0),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Open back behind base at 2.2s; lid hidden when open.
                    if (isOpen)
                      _svg(SvgAssets.chestOpenBack, w, h, key: const ValueKey('chest_open_back')),
                    _svg(SvgAssets.chestBase, w, h, key: const ValueKey('chest_base')),
                    if (!isOpen)
                      _svg(SvgAssets.chestLid, w, h, key: const ValueKey('chest_lid')),
                  ],
                ),
              ),
            ),
          ),

          // Padlock, shackle, and clipped key share ONE transform group so the
          // y=522 clip moves and rotates together with the padlock while falling.
          Transform.rotate(
            angle: isOpeningOrOpen ? 0.0 : idleAngle,
            alignment: Alignment.bottomCenter,
            child: Transform(
              key: const ValueKey('chest_padlock_group'),
              alignment: Alignment.topLeft,
              transform: padlockMatrix,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Transform.translate(
                    key: const ValueKey('chest_padlock_shackle'),
                    offset: Offset(0, shackleDy),
                    child: _svg(SvgAssets.padlockShackle, w, h),
                  ),
                  _svg(
                    SvgAssets.padlockBody,
                    w,
                    h,
                    key: const ValueKey('chest_padlock_body'),
                  ),
                  ClipRect(
                    key: const ValueKey('chest_key_clip'),
                    clipper: _KeyBottomClipper(clipTop: clipTop),
                    child: Transform(
                      key: const ValueKey('chest_lock_key'),
                      alignment: Alignment.topLeft,
                      transform: keyMatrix,
                      child: _svg(SvgAssets.lockKey, w, h),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 12 coins burst at 2.2s and fly to the top coin counter at 3.15s.
          if (isOpen && t < 3.80)
            for (final spec in _coinSpecs)
              _buildFlyingCoin(spec, t, s, burstOrigin, target),

          // "+150" pop badge at 2.75s.
          if (popVisible)
            Positioned(
              left: 0,
              right: 0,
              top: (265.0 - viewBoxMinY) * s,
              child: IgnorePointer(
                child: Center(
                  child: Transform.scale(
                    scale: popScale,
                    child: Container(
                      key: const ValueKey('chest_reward_pop'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.outline, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.buttonShadow,
                            offset: Offset(0, 4),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Text(
                        '+$rewardCoins',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.outline,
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

  Widget _buildFlyingCoin(
    _CoinBurstSpec spec,
    double t,
    double s,
    Offset origin,
    Offset target,
  ) {
    final burstP = Curves.easeOutCubic.transform(
      _seg(t, 2.20 + spec.delay, 2.78 + spec.delay),
    );
    final burstPos = Offset(
      origin.dx + spec.dx * s * burstP,
      origin.dy + spec.dy * s * burstP,
    );

    final flyP = Curves.easeInCubic.transform(
      _seg(t, 3.15 + spec.delay * 0.6, 3.72 + spec.delay * 0.4),
    );
    final pos = Offset.lerp(burstPos, target, flyP)!;
    final coinSize = spec.size * s * (1.0 - 0.35 * flyP);
    final opacity = flyP > 0.85 ? (1.0 - (flyP - 0.85) / 0.15).clamp(0.0, 1.0) : 1.0;

    if (opacity <= 0.01) return const SizedBox.shrink();
    return Positioned(
      left: pos.dx - coinSize / 2,
      top: pos.dy - coinSize / 2,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: SvgPicture.asset(
            SvgAssets.coin,
            width: coinSize,
            height: coinSize,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  static double _idleWobbleAngle(bool isOpeningOrOpen, double phase) {
    if (isOpeningOrOpen) return 0.0;
    // Wobble only during the first 28% of the idle loop so it feels occasional.
    if (phase > 0.28) return 0.0;
    final p = phase / 0.28;
    return math.sin(p * 4 * math.pi) * 0.05 * (1.0 - p);
  }

  Widget _svg(String asset, double w, double h, {Key? key}) => SvgPicture.asset(
        asset,
        key: key,
        width: w,
        height: h,
        fit: BoxFit.fill,
      );
}

class _CoinBurstSpec {
  const _CoinBurstSpec(this.dx, this.dy, this.size, this.delay);

  final double dx;
  final double dy;
  final double size;
  final double delay;
}

/// Clips away everything above `y = 522` in the shared `chest/` viewBox space.
class _KeyBottomClipper extends CustomClipper<Rect> {
  const _KeyBottomClipper({required this.clipTop});

  final double clipTop;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(-400, clipTop, size.width + 800, size.height + 800);

  @override
  bool shouldReclip(covariant _KeyBottomClipper oldClipper) =>
      oldClipper.clipTop != clipTop;
}

class _FlatRaysPainter extends CustomPainter {
  const _FlatRaysPainter({
    required this.origin,
    required this.progress,
    required this.scale,
  });

  final Offset origin;
  final double progress;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = progress < 0.2
        ? progress / 0.2
        : (1.0 - (progress - 0.2) / 0.8).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = const Color(0xFFFFD466).withValues(alpha: opacity * 0.9);
    final radius = (110 + progress * 145) * scale;
    const rayCount = 8;
    for (var i = 0; i < rayCount; i++) {
      final baseAngle = -math.pi + (i + 0.5) * (math.pi / rayCount) + progress * 0.22;
      const spread = 0.095;
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(
          origin.dx + math.cos(baseAngle - spread) * radius,
          origin.dy + math.sin(baseAngle - spread) * radius,
        )
        ..lineTo(
          origin.dx + math.cos(baseAngle + spread) * radius,
          origin.dy + math.sin(baseAngle + spread) * radius,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FlatRaysPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.scale != scale;
}

class _FlatRingPainter extends CustomPainter {
  const _FlatRingPainter({
    required this.origin,
    required this.progress,
    required this.scale,
  });

  final Offset origin;
  final double progress;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final radius = (34 + progress * 165) * scale;
    canvas.drawCircle(
      origin,
      radius,
      Paint()
        ..color = AppColors.surface.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (10 * (1.0 - progress * 0.5) * scale).clamp(2.0, 10.0),
    );
  }

  @override
  bool shouldRepaint(covariant _FlatRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.scale != scale;
}

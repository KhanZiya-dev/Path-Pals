import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cartoon_animal.dart';
import '../../../core/widgets/cartoon_button.dart';
import '../../../core/widgets/jungle_background.dart';
import '../../../core/widgets/wood_banner.dart';
import '../../../data/models/animal_type.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/services/audio_service.dart';
import 'widgets/parental_gate_dialog.dart';
import 'widgets/reset_confirm_dialog.dart';

/// Settings screen matching `Settings.dc.html` from `Path Pals screens-project.zip`
/// (retaining the smooth continuous Volume slider).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _handleResetProgress(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final passedGate = await ParentalGateDialog.show(context);
    if (!passedGate || !context.mounted) return;

    final confirmed = await ResetConfirmDialog.show(context);
    if (!confirmed || !context.mounted) return;

    await ref.read(progressProvider.notifier).resetProgress();
    if (!context.mounted) return;
    ref.read(audioServiceProvider).playTileTap();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        elevation: 0,
        backgroundColor: AppColors.surface,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusTile),
          side: const BorderSide(
            color: AppColors.outline,
            width: AppSizes.outlineWidth,
          ),
        ),
        content: Text(
          'Progress reset!',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final notifier = ref.read(progressProvider.notifier);
    final audio = ref.read(audioServiceProvider);
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) audio.playTileTap();
      },
      child: Scaffold(
        body: JungleBackground(
          showLeaves: true,
          showHill: true,
          hillTopFraction: 0.76,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.spaceMd,
                vertical: AppSizes.spaceSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Tooltip(
                      message: AppStrings.backTooltip,
                      child: SizedBox(
                        width: 84,
                        child: CartoonButton(
                          label: AppStrings.backTooltip,
                          backgroundColor: AppColors.surface,
                          foregroundColor: AppColors.outline,
                          minHeight: 48,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          textStyle: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.outline,
                          ),
                          onPressed: () {
                            audio.playTileTap();
                            context.pop();
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSizes.spaceXs),
                  const Center(
                    child: WoodBanner(
                    title: AppStrings.settingsTitle,
                    fontSize: 40,
                    angle: -0.035,
                    padding: EdgeInsets.symmetric(horizontal: 42, vertical: 10),
                  ),
                ),
                const SizedBox(height: AppSizes.spaceMd),
                _SettingsCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.soundLabel,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.outline,
                        ),
                      ),
                      _ChunkyToggle(
                        key: const ValueKey('toggle_sound'),
                        label: AppStrings.soundLabel,
                        value: progress.soundOn,
                        onChanged: (value) async {
                          await notifier.toggleSound(value);
                          if (value) {
                            await audio.updateSettings(
                              soundOn: true,
                              musicOn: progress.musicOn,
                            );
                            audio.playStarCollect();
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.spaceSm),
                _SettingsCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.musicLabel,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.outline,
                        ),
                      ),
                      _ChunkyToggle(
                        key: const ValueKey('toggle_music'),
                        label: AppStrings.musicLabel,
                        value: progress.musicOn,
                        onChanged: (value) => notifier.toggleMusic(value),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.spaceSm),
                _SettingsCard(
                  child: _VolumeSliderRow(
                    volume: progress.volume,
                    soundOn: progress.soundOn,
                    audio: audio,
                    onVolumeCommitted: notifier.setVolume,
                  ),
                ),
                const SizedBox(height: AppSizes.spaceSm),
                _SettingsCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppStrings.startOverLabel,
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.outline,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 112,
                        child: CartoonButton(
                          label: AppStrings.resetProgress,
                          backgroundColor: AppColors.danger,
                          foregroundColor: AppColors.surface,
                          minHeight: 54,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          textStyle: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.surface,
                          ),
                          onPressed: () => _handleResetProgress(context, ref),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.spaceSm),
                // Full-body Momo peeking above Back home button
                Center(
                  child: CartoonMonkeyFullBody(
                    height: 185,
                    equippedItems: progress.outfitFor(AnimalType.monkey),
                  ),
                ),
                Center(
                  child: SizedBox(
                    width: 220,
                    child: CartoonButton(
                      label: AppStrings.backHomeLabel,
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.outline,
                      minHeight: 60,
                      expandWidth: true,
                      textStyle: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.outline,
                      ),
                      onPressed: () {
                        audio.playTileTap();
                        context.pop();
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.spaceSm),
                Center(
                  child: Text(
                    '${AppStrings.versionLabel} ${AppStrings.appVersion}',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.surface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(28),
          bottomRight: Radius.circular(24),
          bottomLeft: Radius.circular(26),
        ),
        border: Border.all(color: AppColors.outline, width: 3),
        boxShadow: const [
          BoxShadow(
            color: AppColors.buttonShadow,
            offset: Offset(0, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Exact pill switch from `Settings.dc.html` (`#2E8B57` ON / `#B9C6BC` OFF).
class _ChunkyToggle extends StatelessWidget {
  const _ChunkyToggle({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: value,
      label: label,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 92,
          height: 52,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: value ? AppColors.secondary : AppColors.lockedSurface,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppColors.outline, width: 3),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutBack,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.outline, width: 3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VolumeSliderRow extends StatefulWidget {
  const _VolumeSliderRow({
    required this.volume,
    required this.soundOn,
    required this.audio,
    required this.onVolumeCommitted,
  });

  final double volume;
  final bool soundOn;
  final AudioService audio;
  final Future<void> Function(double value) onVolumeCommitted;

  @override
  State<_VolumeSliderRow> createState() => _VolumeSliderRowState();
}

class _VolumeSliderRowState extends State<_VolumeSliderRow> {
  double? _dragVolume;
  DateTime _lastAudioUpdate = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Widget build(BuildContext context) {
    final currentVolume =
        (_dragVolume ?? widget.volume).clamp(0.0, 1.0).toDouble();
    final percent = (currentVolume * 100).round();
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  AppStrings.volumeLabel,
                  maxLines: 1,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.outline,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$percent%',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.outline,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 12,
            activeTrackColor: AppColors.secondary,
            inactiveTrackColor: AppColors.lockedSurface,
            thumbColor: AppColors.primary,
            overlayColor: Colors.transparent,
            thumbShape: const _FlatOutlinedThumbShape(radius: 14),
            trackShape: const RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            value: currentVolume,
            min: 0.0,
            max: 1.0,
            label: '$percent%',
            onChanged: (value) {
              setState(() => _dragVolume = value);
              final now = DateTime.now();
              if (now.difference(_lastAudioUpdate).inMilliseconds >= 32) {
                _lastAudioUpdate = now;
                widget.audio.setVolume(value);
              }
            },
            onChangeEnd: (value) async {
              _dragVolume = value;
              widget.audio.setVolume(value);
              await widget.onVolumeCommitted(value);
              if (!mounted) return;
              setState(() => _dragVolume = null);
              if (widget.soundOn && value > 0) {
                widget.audio.playTileTap();
              }
            },
          ),
        ),
      ],
    );
  }
}

/// Flat `#14213D`-outlined circular slider thumb (zero Material elevation/blur).
class _FlatOutlinedThumbShape extends SliderComponentShape {
  const _FlatOutlinedThumbShape({required this.radius});

  final double radius;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    // Hard bottom shadow offset
    canvas.drawCircle(
      center + const Offset(0, 3),
      radius,
      Paint()..color = AppColors.outline,
    );
    canvas.drawCircle(center, radius, Paint()..color = AppColors.primary);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }
}

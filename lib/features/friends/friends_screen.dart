import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/cartoon_animal.dart';
import '../../core/widgets/cartoon_button.dart';
import '../../data/models/animal_type.dart';
import '../../data/repositories/progress_repository.dart';
import '../../data/services/audio_service.dart';
import '../../game/widgets/cartoon_props.dart';

/// Character encyclopedia screen matching `Friends.dc.html` from `Path Pals screens-project.zip`.
class FriendsScreen extends ConsumerWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final audio = ref.read(audioServiceProvider);
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) audio.playTileTap();
      },
      child: Scaffold(
        backgroundColor: AppColors.skyBackground,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.spaceMd,
                  AppSizes.spaceSm,
                  AppSizes.spaceMd,
                  AppSizes.spaceSm,
                ),
                child: Row(
                  children: [
                    Tooltip(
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
                    const SizedBox(width: AppSizes.spaceXs),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppStrings.friendsTitle,
                          style: textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.outline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.spaceMd,
                  0,
                  AppSizes.spaceMd,
                  AppSizes.spaceMd,
                ),
                children: [
                  _FriendInfoCard(
                    name: AppStrings.nameMomo,
                    subtitle: 'Loves bananas',
                    leading: CartoonAnimal(
                      animal: AnimalType.monkey,
                      size: 104,
                      equippedItems: progress.outfitFor(AnimalType.monkey),
                    ),
                    trailing: const CartoonGoalFood(
                      animal: AnimalType.monkey,
                      size: 54,
                    ),
                  ),
                  const SizedBox(height: AppSizes.spaceMd),
                  _FriendInfoCard(
                    name: AppStrings.nameFinny,
                    subtitle: 'Swims on water only',
                    leading: CartoonAnimal(
                      animal: AnimalType.fish,
                      size: 104,
                      equippedItems: progress.outfitFor(AnimalType.fish),
                    ),
                    trailing: const SeaweedIcon(size: 54),
                  ),
                  const SizedBox(height: AppSizes.spaceMd),
                  _FriendInfoCard(
                    name: AppStrings.nameTilo,
                    subtitle: 'Slow and careful',
                    leading: CartoonAnimal(
                      animal: AnimalType.tortoise,
                      size: 104,
                      equippedItems: progress.outfitFor(AnimalType.tortoise),
                    ),
                    trailing: const CloverLeafIcon(size: 54),
                  ),
                  const SizedBox(height: AppSizes.spaceMd),
                  const _FriendInfoCard(
                    name: AppStrings.nameLeo,
                    subtitle: 'Asleep. Go around!',
                    leading: CartoonLion(size: 100),
                    trailing: ZzzIcon(size: 54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _FriendInfoCard extends StatelessWidget {
  const _FriendInfoCard({
    required this.name,
    required this.subtitle,
    required this.leading,
    required this.trailing,
  });

  final String name;
  final String subtitle;
  final Widget leading;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 150),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: AppSizes.spaceXs,
      ),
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
      child: Row(
        children: [
          SizedBox(width: 104, child: Center(child: leading)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.outline,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.outline,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}

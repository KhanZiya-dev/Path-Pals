import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/cartoon_animal.dart';
import '../../core/widgets/cartoon_button.dart';
import '../../core/widgets/coin_chip.dart';
import '../../data/models/animal_type.dart';
import '../../data/models/dress_up_item.dart';
import '../../data/models/progress.dart';
import '../../data/repositories/progress_repository.dart';
import '../../data/services/audio_service.dart';

/// Dress-up shop matching `Shop.dc.html` from `Path Pals screens-project.zip`.
class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  AnimalType? _selected;
  String _message = 'Tap an item to wear it.';

  String _nameFor(AnimalType animal) => switch (animal) {
        AnimalType.monkey => AppStrings.nameMomo,
        AnimalType.fish => AppStrings.nameFinny,
        AnimalType.tortoise => AppStrings.nameTilo,
      };

  Future<void> _onItemTap(DressUpItem item) async {
    final who = _selected;
    if (who == null) return;
    final audio = ref.read(audioServiceProvider);
    final ok = await ref
        .read(progressProvider.notifier)
        .buyOrToggleOutfitItem(animal: who, item: item);
    if (!mounted) return;
    if (!ok) {
      audio.playFail(isSplash: false);
      setState(() => _message = 'Play more levels to earn coins.');
      return;
    }
    audio.playStarCollect();
    setState(() => _message = 'Tap an item to wear it.');
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final audio = ref.read(audioServiceProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.skyBackground,
      body: SafeArea(
        child: _selected == null
            ? _buildPicker(context, progress, audio, textTheme)
            : _buildDressingRoom(
                context,
                progress,
                audio,
                textTheme,
                _selected!,
              ),
      ),
    );
  }

  Widget _buildPicker(
    BuildContext context,
    Progress progress,
    AudioService audio,
    TextTheme textTheme,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.spaceMd,
            AppSizes.spaceMd,
            AppSizes.spaceMd,
            AppSizes.spaceXs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Who shall we dress?',
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.outline,
                  ),
                ),
              ),
              CartoonButton(
                label: AppStrings.backTooltip,
                backgroundColor: AppColors.surface,
                minHeight: 46,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                onPressed: () {
                  audio.playTileTap();
                  context.pop();
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.spaceMd),
            children: [
              for (final animal in AnimalType.values) ...[
                _FriendPickerCard(
                  animal: animal,
                  name: _nameFor(animal),
                  equippedItems: progress.outfitFor(animal),
                  onTap: () {
                    audio.playTileTap();
                    setState(() {
                      _selected = animal;
                      _message = 'Tap an item to wear it.';
                    });
                  },
                ),
                const SizedBox(height: AppSizes.spaceMd),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDressingRoom(
    BuildContext context,
    Progress progress,
    AudioService audio,
    TextTheme textTheme,
    AnimalType animal,
  ) {
    final worn = progress.outfitFor(animal);
    return Column(
      children: [
        // Exact Shop.dc.html header: Name on left + CoinChip on right
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.spaceMd,
            AppSizes.spaceSm,
            AppSizes.spaceMd,
            0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _nameFor(animal),
                style: textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.outline,
                ),
              ),
              CoinChip(coins: progress.coins),
            ],
          ),
        ),
        // Big 180px animal floating directly on #BFE3F2 sky (no white box!)
        CartoonAnimal(
          animal: animal,
          size: 168,
          mood: AnimalMood.idle,
          equippedItems: worn,
        ),
        const SizedBox(height: 4),
        // Compact 2x3 grid of accessory preview + button cards matching Shop.dc.html
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.spaceMd,
              vertical: 6,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.24,
            ),
            itemCount: DressUpItem.catalog.length,
            itemBuilder: (context, index) {
              final item = DressUpItem.catalog[index];
              final isOwned = progress.ownedItems.contains(item.name);
              final isWorn = worn.contains(item.name);

              final label = isWorn
                  ? 'Take off'
                  : isOwned
                      ? 'Wear'
                      : '${item.price}';

              return Semantics(
                label: item.name,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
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
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AccessoryPreview(
                            itemName: item.name,
                            size: 74,
                            animal: animal,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      _ShopActionButton(
                        label: label,
                        showCoin: !isOwned && !isWorn,
                        onTap: () => _onItemTap(item),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.spaceSm),
          child: Text(
            _message,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.outline,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.spaceSm),
          child: SizedBox(
            width: 210,
            child: CartoonButton(
              label: AppStrings.chooseFriendLabel,
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.outline,
              minHeight: 52,
              expandWidth: true,
              textStyle: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.outline,
              ),
              onPressed: () {
                audio.playTileTap();
                setState(() => _selected = null);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _ShopActionButton extends StatelessWidget {
  const _ShopActionButton({
    required this.label,
    required this.showCoin,
    required this.onTap,
  });

  final String label;
  final bool showCoin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CartoonPressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 112, minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.outline, width: 3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showCoin) ...[
              const CoinIcon(size: 20),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.outline,
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FriendPickerCard extends StatelessWidget {
  const _FriendPickerCard({
    required this.animal,
    required this.name,
    required this.equippedItems,
    required this.onTap,
  });

  final AnimalType animal;
  final String name;
  final List<String> equippedItems;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CartoonPressable(
      onTap: onTap,
      child: Container(
        height: 156,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.spaceMd),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(30),
            bottomRight: Radius.circular(26),
            bottomLeft: Radius.circular(28),
          ),
          border: Border.all(color: AppColors.outline, width: 3),
          boxShadow: const [
            BoxShadow(
              color: AppColors.buttonShadow,
              offset: Offset(0, 7),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CartoonAnimal(
              animal: animal,
              size: 112,
              mood: AnimalMood.idle,
              equippedItems: equippedItems,
            ),
            const SizedBox(width: AppSizes.spaceSm),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.outline,
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

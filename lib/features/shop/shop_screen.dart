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
    final progress = ref.read(progressProvider);
    final isOwned = progress.ownedItems.contains(item.name);

    if (!isOwned) {
      if (progress.coins < item.price) {
        audio.playFail(isSplash: false);
        final shortfall = item.price - progress.coins;
        await _showFlatDialog(
          message: 'You need $shortfall more coins',
          primaryLabel: AppStrings.goBackLabel,
        );
        return;
      }

      final confirmed = await _showConfirmBuyDialog(item.price);
      if (!mounted || confirmed != true) return;
    }

    final ok = await ref
        .read(progressProvider.notifier)
        .buyOrToggleOutfitItem(animal: who, item: item);
    if (!mounted) return;
    if (!ok) {
      audio.playFail(isSplash: false);
      final latestCoins = ref.read(progressProvider).coins;
      final shortfall = (item.price - latestCoins).clamp(1, 999999);
      await _showFlatDialog(
        message: 'You need $shortfall more coins',
        primaryLabel: AppStrings.goBackLabel,
      );
      return;
    }
    audio.playStarCollect();
    setState(() => _message = 'Tap an item to wear it.');
  }

  Future<bool?> _showConfirmBuyDialog(int price) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(AppSizes.spaceMd),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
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
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Buy for $price coins?',
                textAlign: TextAlign.center,
                style:
                    Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                          color: AppColors.outline,
                        ),
              ),
              const SizedBox(height: AppSizes.spaceMd),
              Row(
                children: [
                  Expanded(
                    child: CartoonButton(
                      label: 'No',
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.outline,
                      expandWidth: true,
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                    ),
                  ),
                  const SizedBox(width: AppSizes.spaceSm),
                  Expanded(
                    child: CartoonButton(
                      label: 'Yes',
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.outline,
                      expandWidth: true,
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showFlatDialog({
    required String message,
    required String primaryLabel,
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(AppSizes.spaceMd),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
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
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                textAlign: TextAlign.center,
                style:
                    Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                          color: AppColors.outline,
                        ),
              ),
              const SizedBox(height: AppSizes.spaceMd),
              CartoonButton(
                label: primaryLabel,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.outline,
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  DressUpItem? _cheapestUnowned(Progress progress) {
    DressUpItem? cheapest;
    for (final item in DressUpItem.catalog) {
      if (progress.ownedItems.contains(item.name)) continue;
      if (cheapest == null || item.price < cheapest.price) {
        cheapest = item;
      }
    }
    return cheapest;
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final audio = ref.read(audioServiceProvider);
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: _selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          audio.playTileTap();
          return;
        }
        if (_selected != null) {
          audio.playTileTap();
          setState(() => _selected = null);
        }
      },
      child: Scaffold(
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
                    'Who shall we dress?',
                    style: textTheme.headlineMedium?.copyWith(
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
        // Header: top-left Back + Name + CoinChip on right
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.spaceMd,
            AppSizes.spaceSm,
            AppSizes.spaceMd,
            0,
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
                      setState(() => _selected = null);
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
                    _nameFor(animal),
                    style: textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.outline,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.spaceXs),
              CoinChip(coins: progress.coins),
            ],
          ),
        ),
        // Big 180px animal floating directly on #BFE3F2 sky (no white box!)
        CartoonAnimal(
          animal: animal,
          size: 148,
          mood: AnimalMood.idle,
          equippedItems: worn,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.spaceMd,
            vertical: 4,
          ),
          child: _NextItemProgressBar(
            coins: progress.coins,
            nextItem: _cheapestUnowned(progress),
          ),
        ),
        const SizedBox(height: 2),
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

class _NextItemProgressBar extends StatelessWidget {
  const _NextItemProgressBar({
    required this.coins,
    required this.nextItem,
  });

  final int coins;
  final DressUpItem? nextItem;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (nextItem == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.outline, width: 2.5),
        ),
        child: Text(
          'All items owned!',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.outline,
          ),
        ),
      );
    }

    final target = nextItem!;
    final ratio = (coins / target.price).clamp(0.0, 1.0);
    final label = coins >= target.price
        ? 'Ready: ${target.name}!'
        : '${target.name}: $coins / ${target.price}';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.outline,
          ),
        ),
        const SizedBox(height: 3),
        Container(
          height: 14,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: AppColors.outline, width: 2.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: ratio,
            child: const ColoredBox(color: AppColors.primary),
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

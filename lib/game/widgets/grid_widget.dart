import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_sizes.dart';
import '../../data/models/level_data.dart';
import '../../data/models/tile_data.dart';
import '../engine/game_controller.dart';
import '../engine/path_finder.dart';
import 'animal_walker.dart';
import 'tile_widget.dart';

/// Responsive puzzle grid where each cell listens only to its own
/// [ValueNotifier<TileViewState>] so tapping a tile rebuilds **only that tile**.
class GridWidget extends StatelessWidget {
  const GridWidget({
    super.key,
    required this.controller,
    required this.level,
    required this.onTileTap,
    required this.walkerFrom,
    required this.walkerTo,
    required this.walkerProgress,
    required this.collectedStars,
    required this.isInteractiveListenable,
    required this.hintedPosListenable,
    required this.hasTappedOnceListenable,
    this.tutorialTilePos,
    this.lockBubbleTilePos,
    this.failOutcome,
    this.failReason = FailReason.none,
    this.failAnimProgress = 0,
    this.equippedItems = const [],
  });

  final GameController controller;
  final LevelData level;
  final ValueChanged<GridPos> onTileTap;
  final GridPos walkerFrom;
  final GridPos walkerTo;
  final double walkerProgress;
  final Set<GridPos> collectedStars;
  final ValueListenable<bool> isInteractiveListenable;
  final ValueListenable<GridPos?> hintedPosListenable;
  final ValueListenable<bool> hasTappedOnceListenable;
  final GridPos? tutorialTilePos;
  final GridPos? lockBubbleTilePos;
  final WalkOutcome? failOutcome;
  final FailReason failReason;
  final double failAnimProgress;
  final List<String> equippedItems;

  static const double _tileGap = 6.0;
  static const double _boardPadding = 10.0;

  @override
  Widget build(BuildContext context) {
    final tileGap = (level.cols >= 6 || level.rows >= 6) ? 4.0 : _tileGap;
    final boardPad = (level.cols >= 6 || level.rows >= 6) ? 6.0 : _boardPadding;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availWidth = math.max(
          200.0,
          constraints.maxWidth - (boardPad * 2) - (AppSizes.outlineWidth * 2),
        );
        final availHeight = math.max(
          200.0,
          constraints.maxHeight - (boardPad * 2) - (AppSizes.outlineWidth * 2),
        );

        final maxTileW =
            (availWidth - (tileGap * (level.cols - 1))) / level.cols;
        final maxTileH =
            (availHeight - (tileGap * (level.rows - 1))) / level.rows;
        final tileSize = math
            .min(maxTileW, maxTileH)
            .clamp(AppSizes.minTileSize, 84.0);

        final gridWidth = level.cols * tileSize + (level.cols - 1) * tileGap;
        final gridHeight = level.rows * tileSize + (level.rows - 1) * tileGap;

        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: EdgeInsets.all(boardPad),
              child: SizedBox(
                width: gridWidth,
                height: gridHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var r = 0; r < level.rows; r++) ...[
                          if (r > 0) SizedBox(height: tileGap),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var c = 0; c < level.cols; c++) ...[
                                if (c > 0) SizedBox(width: tileGap),
                                _ReactiveGridCell(
                                  pos: GridPos(r, c),
                                  levelId: level.id,
                                  animal: level.animal,
                                  tileSize: tileSize,
                                  tileListenable:
                                      controller.tileNotifierAt(GridPos(r, c)),
                                  isInteractiveListenable:
                                      isInteractiveListenable,
                                  hintedPosListenable: hintedPosListenable,
                                  hasTappedOnceListenable:
                                      hasTappedOnceListenable,
                                  isTutorialTarget:
                                      tutorialTilePos == GridPos(r, c),
                                  isLockBubbleTarget:
                                      lockBubbleTilePos == GridPos(r, c),
                                  starCollected:
                                      collectedStars.contains(GridPos(r, c)),
                                  onTap: () => onTileTap(GridPos(r, c)),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                    AnimalWalker(
                      animal: level.animal,
                      tileSize: tileSize,
                      tileGap: tileGap,
                      fromPos: walkerFrom,
                      toPos: walkerTo,
                      stepProgress: walkerProgress,
                      failOutcome: failOutcome,
                      failReason: failReason,
                      failAnimProgress: failAnimProgress,
                      equippedItems: equippedItems,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReactiveGridCell extends StatelessWidget {
  const _ReactiveGridCell({
    required this.pos,
    required this.levelId,
    required this.animal,
    required this.tileSize,
    required this.tileListenable,
    required this.isInteractiveListenable,
    required this.hintedPosListenable,
    required this.hasTappedOnceListenable,
    required this.isTutorialTarget,
    required this.isLockBubbleTarget,
    required this.starCollected,
    required this.onTap,
  });

  final GridPos pos;
  final int levelId;
  final dynamic animal;
  final double tileSize;
  final ValueListenable<TileViewState> tileListenable;
  final ValueListenable<bool> isInteractiveListenable;
  final ValueListenable<GridPos?> hintedPosListenable;
  final ValueListenable<bool> hasTappedOnceListenable;
  final bool isTutorialTarget;
  final bool isLockBubbleTarget;
  final bool starCollected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        tileListenable,
        isInteractiveListenable,
        hintedPosListenable,
        if (isTutorialTarget || isLockBubbleTarget) hasTappedOnceListenable,
      ]),
      builder: (context, _) {
        final tileState = tileListenable.value;
        final isInteractive = isInteractiveListenable.value;
        final isHinted = hintedPosListenable.value == pos;
        final showTutorial =
            isTutorialTarget && !hasTappedOnceListenable.value && isInteractive;
        final showLockBubble =
            isLockBubbleTarget && !hasTappedOnceListenable.value && isInteractive;

        return TileWidget(
          key: ValueKey('tile_${levelId}_${pos.row}_${pos.col}'),
          tile: tileState.tile,
          visualTurns: tileState.turns,
          animal: animal,
          size: tileSize,
          isInteractive: isInteractive,
          isHinted: isHinted,
          showTutorialHand: showTutorial,
          showLockBubble: showLockBubble,
          starCollected: starCollected,
          onTap: onTap,
        );
      },
    );
  }
}

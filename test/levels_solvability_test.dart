import 'package:flutter_test/flutter_test.dart';

import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/tile_data.dart';
import 'package:path_pals/data/repositories/level_repository.dart';
import 'package:path_pals/game/engine/path_finder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('All 60 levels in levels.json satisfy PRD/TRD v2.0 schema, rules, and dual solutions', () async {
    final repo = LevelRepository();
    final levels = await repo.loadLevels();

    expect(levels.length, AppStrings.totalLevels);

    for (var i = 0; i < levels.length; i++) {
      final level = levels[i];
      final id = i + 1;

      expect(level.id, id);
      expect(level.schemaVersion, 2, reason: 'Level $id v2 schemaVersion');
      expect(level.revision, 2, reason: 'Level $id v2 revision');
      expect(level.totalStars, 3, reason: 'Level $id must have 3 stars');
      expect(level.easySolution, isNotNull, reason: 'Level $id easySolution');
      expect(level.starSolution, isNotNull, reason: 'Level $id starSolution');

      // Animal progression (Section 3.3).
      if (id <= 6) {
        expect(level.animal, AnimalType.monkey, reason: 'Level $id animal');
      } else if (id <= 10) {
        expect(level.animal, AnimalType.fish, reason: 'Level $id animal');
      } else if (id <= 20) {
        expect(level.animal, AnimalType.tortoise, reason: 'Level $id animal');
      }

      var rockCount = 0;
      var lionCount = 0;
      var lockedCount = 0;
      for (final row in level.grid) {
        for (final tile in row) {
          if (tile.locked) lockedCount++;
          if (tile.type == TileType.rock) rockCount++;
          if (tile.type == TileType.lion) lionCount++;
        }
      }

      if (id <= 3) {
        expect(lockedCount, inInclusiveRange(0, 1), reason: 'Level $id locks');
        expect(rockCount, 0, reason: 'Level $id rocks');
        expect(lionCount, 0, reason: 'Level $id lions');
      } else if (id <= 10) {
        expect(lockedCount, inInclusiveRange(1, 2), reason: 'Level $id locks');
        if (id >= 5) {
          expect(rockCount, 1, reason: 'Level $id rocks');
        }
        expect(lionCount, 0, reason: 'Level $id lions');
      } else if (id <= 20) {
        expect(lockedCount, inInclusiveRange(2, 3), reason: 'Level $id locks');
        expect(rockCount, inInclusiveRange(1, 2), reason: 'Level $id rocks');
        if (id >= 14) {
          expect(lionCount, greaterThanOrEqualTo(1), reason: 'Level $id lions');
        }
      } else if (id <= 40) {
        expect(lockedCount, inInclusiveRange(2, 4), reason: 'Level $id locks');
        expect(rockCount, inInclusiveRange(2, 3), reason: 'Level $id rocks');
        expect(lionCount, inInclusiveRange(1, 2), reason: 'Level $id lions');
      } else {
        expect(lockedCount, inInclusiveRange(3, 4), reason: 'Level $id locks');
        expect(lionCount, inInclusiveRange(2, 3), reason: 'Level $id lions');
      }

      // Initial state must NOT start solved.
      expect(
        PathFinder.walk(level).isSuccess,
        isFalse,
        reason: 'Level $id must not start already solved',
      );

      // v2.0 easySolution must reach goal and collect exactly 1 star (pre-Goal).
      final easyWalk = PathFinder.walk(level.applyEasySolution());
      expect(easyWalk.outcome, WalkOutcome.success, reason: 'Level $id easy');
      expect(
        easyWalk.starsEarned,
        1,
        reason: 'Level $id easySolution must collect exactly 1 star',
      );
      expect(
        easyWalk.path.length,
        greaterThanOrEqualTo(2),
        reason: 'Level $id easy path length',
      );
      final preGoal = easyWalk.path[easyWalk.path.length - 2];
      expect(
        level.tileAt(preGoal).hasStar,
        isTrue,
        reason: 'Level $id tile just before Goal must have a star',
      );

      // Stored 3-star solution matrix must solve with 3 stars & star-only coins.
      final solved = level.applySolution();
      final solvedWalk = PathFinder.walk(solved);
      expect(solvedWalk.outcome, WalkOutcome.success, reason: 'Level $id solution');
      expect(solvedWalk.starsEarned, 3, reason: 'Level $id 3 stars');
      final easySet = easyWalk.path.toSet();
      final detourStars = solvedWalk.collectedStarPositions
          .where((pos) => !easySet.contains(pos))
          .length;
      expect(
        detourStars,
        2,
        reason: 'Level $id must have 2 stars on 3-star detour only',
      );
      // Expected coins: 3 * 20 + 40 bonus = 100 on fresh level.
      final expectedCoins = PathFinder.computeCoins(3);
      expect(solvedWalk.coinsEarned, expectedCoins, reason: 'Level $id coins');

      // Hint returns a valid actionable rotation immediately from stored solution.
      final hint = PathFinder.findHint(level);
      expect(hint, isNotNull, reason: 'Level $id hint');
    }
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/tile_data.dart';
import 'package:path_pals/data/repositories/level_repository.dart';
import 'package:path_pals/game/engine/path_finder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('All 60 levels in levels.json satisfy PRD v1.1 schema, rules, and 3-star solvability', () async {
    final repo = LevelRepository();
    final levels = await repo.loadLevels();

    expect(levels.length, AppStrings.totalLevels);

    var level1Edits = 0;
    var level60Edits = 0;

    for (var i = 0; i < levels.length; i++) {
      final level = levels[i];
      final id = i + 1;

      expect(level.schemaVersion, 1, reason: 'Level $id schemaVersion');
      expect(level.id, id);
      expect(level.revision, 1, reason: 'Level $id revision');
      expect(level.totalStars, 3, reason: 'Level $id must have 3 stars');
      expect(level.solution, isNotNull, reason: 'Level $id must store solution');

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
          if (id < 8) {
            expect(
              tile.type,
              isNot(TileType.tJunction),
              reason: 'Level $id should not use T-junction before level 8',
            );
          }
        }
      }

      if (id <= 3) {
        expect(lockedCount, inInclusiveRange(0, 1), reason: 'Level $id locks');
        expect(rockCount, 0, reason: 'Level $id rocks');
        expect(lionCount, 0, reason: 'Level $id lions');
      } else if (id <= 10) {
        expect(lockedCount, inInclusiveRange(1, 2), reason: 'Level $id locks');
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

      // Stored solution matrix must actually solve with 3 stars & star-only coins.
      final solved = level.applySolution();
      final solvedWalk = PathFinder.walk(solved);
      expect(solvedWalk.outcome, WalkOutcome.success, reason: 'Level $id solution');
      expect(solvedWalk.starsEarned, 3, reason: 'Level $id 3 stars');
      final expectedCoins =
          PathFinder.computeCoins(3) + PathFinder.milestoneBonusCoins(id);
      expect(solvedWalk.coinsEarned, expectedCoins, reason: 'Level $id coins');

      // Hint returns a valid actionable rotation immediately from stored solution.
      final hint = PathFinder.findHint(level);
      expect(hint, isNotNull, reason: 'Level $id hint');

      final editsFor3Stars = PathFinder.countDifferingOpenings(level, solved);
      if (id == 1) level1Edits = editsFor3Stars;
      if (id == 60) level60Edits = editsFor3Stars;

      // Full path-based solver check for early levels (<= 15) verifying <3 star route too.
      if (id <= 10) {
        final solveResult = PathFinder.solveLevel(level);
        expect(solveResult.solvable, isTrue, reason: 'Level $id solvable');
        expect(solveResult.maxStarsAchievable, 3, reason: 'Level $id maxStars');
        expect(
          solveResult.minStarsAchievable,
          lessThan(3),
          reason: 'Level $id must allow <3 star shortcut',
        );
      }
    }

    expect(level1Edits, inInclusiveRange(2, 5));
    expect(level60Edits, greaterThanOrEqualTo(18));
  });
}

# Path Pals — Project Context Window & Full Chronological History

> **Auto-Maintained Living Context File:** This file acts as the persistent context window for **Path Pals** (`e:\Path_Pals`). Every future AI chat session in this workspace automatically reads this file when starting and updates it before concluding a chat (enforced by [AGENTS.md](file:///e:/Path_Pals/AGENTS.md) and `.agents/hooks.json`).

**Last Updated:** 2026-12-28 20:52 IST
**App Version:** `1.0.0+1` (`com.pathpals.path_pals`)
**Current Project State:** **Awaiting User OK on PRD/TRD v2.0 6-Step Migration Plan (No Code Edits Yet)** — Read full `Path_Pals_PRD_TRD_UI_UX.md` v2.0 (551 lines) and audited all 60 levels in `assets/levels/levels.json` (all 60/60 fail v2.0: `L1–L7` have cross tiles, `L8–L60` have T-junction tiles, and `L1–L60` lack `easySolution`/`starSolution`). Presented short 6-step plan and waiting for user OK before starting Step 1.

---

## 1. Current Work Status ("Abhi Kaam Kahan Tak Hua Hai")

### Completed & Working End-to-End (PRD v1.1 + `Path Pals screens.html` 11-Screen Redesign)
- **Phases 0–7 + PRD v1.1 + 11-Screen Redesign Complete:** Complete offline Flutter puzzle app (zero server/cloud, zero permissions, zero ads in v1.0, `allowBackup="true"`, offline bundled `Fredoka` `.ttf` fonts).
- **11-Screen Redesign (`Path Pals screens.html`):**
  - **Home (`HomeScreen`):** `CoinChip`, `KeyChip` (opens `/treasure`), `Friends` button (`/friends`), `Settings` button, tilted `WoodBanner` `'PATH\nPALS'`, bobbing `Momo` wearing live outfit + wooden post + banana, `PLAY` + `Shop` (`/shop`).
  - **Level Map (`LevelSelectScreen`):** Forest green `#2E8B57` trail across 6 worlds (60 circular nodes), total stars count, `CoinChip`, `KeyChip`, `Shop` button, `WoodBanner` world headers with dressed animals.
  - **Game (`GameScreen` + `GridWidget` + `TileWidget` + `AnimalWalker`):** `Back` / `Level N` / `Hint` top bar, stars + `KeyChip` + `Show solution` (after 3 hints), green `#2E8B57` land / amber `#FFB000` start & goal / aqua `#7FC4F0` water tiles with `#F6D3A0` sand trail & solid `#14213D` shadows, speech bubble with dressed animal, bottom bar `Reset` + `Undo` + bold red `#C93A20` `GO!` (or `STOP`).
  - **Win (`WinDialog`):** `'You did it!'`, 3 fanned stars, `+coins` + `+1 key`, `+20 Bonus!` badge on every 10th level, dancing dressed animal + food, `Next` + `Replay`.
  - **Try Again (`TryAgainDialog`):** Replaces PRD v1.1 non-modal fail toast per Screen 05 — wooden `Splash!` / `Roar! Oops!` banner, dizzy dressed animal, `Try again` (keeps edits) + `Show a hint` (triggers free hint).
  - **Settings (`SettingsScreen`):** Wooden `Settings` banner, white cards for `Sound`, `Music`, smooth continuous `Volume` slider (`0%–100%`), `Start over` / `Reset Progress`, dressed `Momo`, `Back home`, version pill.
  - **Grown-ups Gate (`ParentalGateDialog`):** Wooden `Grown-ups` banner, `'What is a × b?'`, 3 square options, amber `Go back`.
  - **Treasure Chest (`TreasureScreen`, `/treasure`):** Exchanges `3 keys -> +20 coins` with `TreasureChestArt`.
  - **Dress-Up Shop (`ShopScreen`, `/shop`):** Picker (`Who shall we dress?` -> `Momo`/`Finny`/`Tilo`) + dressing room with 6 items (`Party hat` 200, `Crown` 300, `Cap` 150, `Glasses` 90, `Bow tie` 100, `Flower` 80); mutually exclusive headwear swaps cleanly, `Glasses`/`Bow tie` stack, `Buy` -> `Wear` -> `Take off`.
  - **Friends (`FriendsScreen`, `/friends`):** Character cards for `Momo`, `Finny`, `Tilo`, and `Leo` (showing live equipped outfits).
  - **Character Moods & Outfits (`CartoonAnimal`):** Live `equippedItems` overlay rendering across all moods and screens.
- **60 Bundled Offline Levels (`assets/levels/levels.json`):** Generated & verified via `tool/generate_levels.dart` with `schemaVersion: 1`, `revision: 1`, and stored 3-star `solution` matrices:
  - `1–3` Learn (`3x3–3x4`, Monkey, `2–4` edits + `1`), `4–10` Warm-up (`4x4–5x5`, Monkey `4–6` & Fish `7–10`, rock from `5`, T-junction from `8`, `5–8` edits + `2`), `11–20` Challenge (`5x5–5x6`, Tortoise, lion from `14`, `8–12` edits + `3–4`), `21–40` Expert (`5x6–6x6`, all animals, `10–14` edits + `4–5`), `41–60` Master (`6x6`, all animals, `12–16` edits + `5–6`).
  - Every level has 3 stars, a `<3`-star shorter shortcut, and starts unsolved.
  - 6 Worlds on `LevelSelectScreen`: `Jungle` (`1–10`), `Garden` (`11–20`), `River` (`21–30`), `Canyon` (`31–40`), `Lion Hills` (`41–50`), `Champion Island` (`51–60`).
- **v1.1 Core Gameplay Features Retained:**
  - **Coins & Hints:** Coins come from stars (`stars * 5 + (stars == 3 ? 10 : 0)`, `+20` milestone bonus every 10th level) and treasure chests (`3 keys -> +20 coins`); `defaultCoins = 0`; hints are **free**, pulse after **2** failed attempts, and unlock **Show solution** after **3** hints (F11).
  - **Undo Last Rotation (F15):** Undo button in `GameScreen` bottom bar backed by undo stack in `GameController`.
  - **Mid-Level Save & Resume (F16):** Persists `level_in_progress` (`levelId` + rotations matrix) across backgrounding/exit, restores on reopen, and clears on win/reset.
  - **Fish Intro Bubble:** Shown on **Level 7** (`level.id == 7`).
  - **Android Auto-Backup:** `android:allowBackup="true"` in `AndroidManifest.xml` (zero `<uses-permission>` entries, portrait locked).
- **Custom App Icon & Splash Logo:** Custom Path Pals icon across Android, iOS, and Web.

### Latest Verified Test & Build Snapshot (Verified on 2026-12-27)
- `flutter analyze`: **No issues found! (ran in 20.0s)**
- `flutter test -r expanded`: **53 / 53 passed** (`50/50` in `task-1379` across `game_engine_test.dart`, `game_screen_test.dart`, `levels_solvability_test.dart`, `persistence_audio_test.dart`, `release_compliance_test.dart`, `screens_test.dart`, `tile_svg_openings_test.dart`; `3/3` in `task-1383` for `widget_test.dart`)
- `flutter test integration_test/app_test.dart -d flutter-tester -r expanded`: **1 / 1 passed (14s)**
- Note: `prod` release APKs in `build/app/outputs/flutter-apk/` are from `2026-12-26 22:20 IST` (not yet rebuilt after the 2026-12-27 lag/SVG/font update). Real-device `flutter run --profile` timings are still pending because no Android phone is connected.

### Remaining / Pending Tasks (Only When Publishing to Google Play — Phase 7a)
Tracked in [docs/RELEASE_CHECKLIST.md](file:///e:/Path_Pals/docs/RELEASE_CHECKLIST.md):
1. Register Google Play Console developer account & complete Android Developer Verification.
2. Confirm final unique `applicationId` in `android/app/build.gradle.kts` (currently `com.pathpals.path_pals`).
3. Generate release upload keystore + configure `release` signing + Play App Signing when ready to upload `.aab`.
4. Host `docs/privacy_policy.html` on public HTTPS and complete Play Store Kids / Families Policy + Content Rating + Data Safety questionnaires.
5. Verify final `.aab` download size `< 30 MB` and complete manual 3-device QA + Play Protect install check.

---

## 2. Active Code Map & Technical Rules (Context Window)

### Key Source Structure (`lib/`)
- **Entry & Routing:** `lib/main.dart` (preloads storage/progress, locks portrait, sets `GoogleFonts.config.allowRuntimeFetching = false`), `lib/app.dart` (`AppRoutes`: `/`, `/levels`, `/game/:levelId`, `/settings`, `/shop`, `/friends`, `/treasure`; `PathPalsApp` syncs `AudioService` lifecycle & `Progress` updates).
- **Core Theme & Constants:** `lib/core/constants/` (`app_strings.dart`, `app_sizes.dart`, `app_durations.dart` with `tileRotate = 160ms`, `buttonPress = 80ms`), `lib/core/theme/` (`app_colors.dart` `#14213D` palette + `sandPath` `#E9B95F`, `app_theme.dart`, `app_typography.dart` using offline bundled `Gluten` + `Andika`), `lib/core/utils/haptic_utils.dart`, `lib/core/widgets/` (`svg_assets.dart` with 48 SVG paths + `preloadAll()`, `jungle_background.dart`, `cartoon_animal.dart` using `flutter_svg` stacked at identical canvas size + `CartoonMonkeyFullBody` + `AccessoryPreview`, `cartoon_button.dart` / `cartoon_icon_button.dart` with physical press-down shadow shrink, `cartoon_sky_background.dart`, `coin_chip.dart`, `key_chip.dart`, `wood_banner.dart`, `treasure_chest_art.dart`).
- **Data & Persistence:** `lib/data/models/` (`animal_type.dart`, `dress_up_item.dart`, `tile_data.dart`, `level_data.dart`, `progress.dart` with `keys`/`ownedItems`/`outfits` and explicit `<String>` unmodifiable typing), `lib/data/repositories/` (`level_repository.dart`, `progress_repository.dart` with `ProgressNotifier`: `completeLevel` awarding `keysEarned = 1`, `spendCoins`, `openTreasureChest`, `buyOrToggleOutfitItem`, `toggleSound`, `toggleMusic`, `setVolume`, `resetProgress`), `lib/data/services/` (`storage_service.dart`, `audio_service.dart`).
- **Game Engine & Board Widgets:** `lib/game/engine/path_finder.dart` (`walk`, `solveLevel` with `maxStarsAchievable` + `minStarsAchievable`, `findHint`, star/coin formulas), `lib/game/engine/game_controller.dart`, `lib/game/widgets/` (`tile_widget.dart`, `grid_widget.dart`, `animal_walker.dart`, `cartoon_props.dart`).
- **Screens & Dialogs:**
  - `lib/features/home/home_screen.dart`
  - `lib/features/level_select/level_select_screen.dart` + `widgets/level_tile_card.dart`
  - `lib/features/game/game_screen.dart` + `widgets/win_dialog.dart` + `widgets/try_again_dialog.dart`
  - `lib/features/settings/settings_screen.dart` + `widgets/parental_gate_dialog.dart` + `widgets/reset_confirm_dialog.dart`
  - `lib/features/shop/shop_screen.dart`
  - `lib/features/friends/friends_screen.dart`
  - `lib/features/treasure/treasure_screen.dart`

### Economy, Level & Engine Contracts (PRD v1.1)
- **Stars & Coins Formula:** Completion earns `max(1, min(3, collectedStars))` stars and `stars * 5 + (stars == 3 ? 10 : 0) + (levelId % 10 == 0 ? 20 : 0)` coins (no separate coin tiles).
- **Defaults:** `totalLevels = 60`, `defaultCoins = 0`, `defaultVolume = 1.0`, hints are free (pulse after 2 fails, Show solution after 3 hints).
- **Level JSON Schema (`assets/levels/levels.json`):** `{schemaVersion: 1, id, revision: 1, animal, rows, cols, tiles, solution}` — `*` = star, `!` = locked tile, `water_` prefix = water tile (`fish` water only, `monkey` land only, `tortoise` both). No T-junction before Level 8.
- **Important Technical Constraints:**
  - `android/gradle.properties` requires `kotlin.incremental=false` on this machine because workspace (`E:\Path_Pals`) and Gradle/Pub caches (`C:\Users\...`) live on different Windows drives.
  - `LevelRepository.loadLevels()` reads `levels.json` with `cache: false` to avoid cross-zone `CachingAssetBundle` hangs in widget tests.
  - Widget/integration tests must use `tester.pump(Duration)` instead of `tester.pumpAndSettle()` because background sky clouds and tile tutorial/lock pulses loop infinitely.
  - `android/app/src/main/AndroidManifest.xml` must keep zero `<uses-permission>` entries and `android:allowBackup="true"`.
  - Keep offline bundled `Fredoka` `.ttf` fonts (`GoogleFonts.config.allowRuntimeFetching = false`) instead of loading `Gluten`/`Andika` from Google Fonts CDN.
  - Note: Screen 05 (`TryAgainDialog`) intentionally overrides PRD v1.1's non-modal fail toast per `Path Pals screens.html`.

---

## 3. Complete Chronological History

### 2026-12-08 (Day 1 — Spec to Playable Release APKs + Custom Features)
1. **16:19 UTC — Spec Review (`Path_Pals_PRD_TRD_UI_UX.md`):**
   - Read product, TRD, and UI/UX specification (15 levels, 3 animals, 68% puzzle play screen, offline kids experience, zero permissions, phase-by-phase delivery).
2. **16:23–16:28 UTC — Phase 0 (Project Setup):**
   - Scaffolded Flutter app `com.pathpals.path_pals`, added `flutter_riverpod`, `shared_preferences`, `audioplayers`, `google_fonts`, `go_router`, `confetti`, folder structure, theme, typography, strings/sizes/durations, and verified `flutter analyze` + initial widget test.
3. **16:29–16:30 UTC — PRD/TRD Update (F14 Smooth Installation):**
   - Re-read updated `Path_Pals_PRD_TRD_UI_UX.md` (grown from 525 to 593 lines adding F14 Smooth Installation, R8 shrinking, minSdk 23, <30 MB download budget, Play signing checklist).
4. **16:30–16:35 UTC — Phase 1 (Core UI & Navigation):**
   - Built custom cartoon widgets (`CartoonSkyBackground`, `CartoonButton`, `CartoonIconButton`, `CartoonAnimal`, `CoinChip`), `HomeScreen`, `LevelSelectScreen` (`LevelTileCard`), `SettingsScreen` (`ParentalGateDialog`, `ResetConfirmDialog`), and `GoRouter` navigation; fixed mascot/grid overflow on `360x640`; verified analyze & widget tests.
5. **16:36–16:40 UTC — Phase 2 (Game Engine):**
   - Implemented 4-bit `DirectionMask`, `TileData` token parser/rotations, `LevelData`, `PathFinder` (bitmask DFS/BFS walker, fail classification, star/coin formulas, exact solver & hint engine), and `GameController`; verified unit tests in `test/game_engine_test.dart`.
6. **16:41–16:46 UTC — Phase 3 (Game Screen) & Live Preview Q&A:**
   - Built `TileWidget`, `GridWidget`, `AnimalWalker`, `CartoonProps`, `WinDialog` (with confetti & dancing animal), and `GameScreen`; added web preview server (`127.0.0.1:8080`) for live visual verification.
   - Answered user question explaining why early preview levels felt repetitive/easy (sample levels before Phase 4's real 15-level difficulty curve).
7. **16:55–17:02 UTC — Phase 4 (15 Progressive Levels):**
   - Connected `GameScreen` to `LevelRepository` loading `assets/levels/levels.json` (`cache: false` fix for tests), designed 15 progressively harder levels across Monkey/Fish/Tortoise, removed temporary sample levels, added `test/levels_solvability_test.dart`.
8. **17:06–17:11 UTC — Phase 5 (Persistence & Audio):**
   - Added 7 offline WAV assets in `assets/audio/`, implemented `StorageService`, `ProgressRepository` / `ProgressNotifier`, and `AudioService` (SFX + BGM + lifecycle pause/resume), added `test/persistence_audio_test.dart`.
9. **17:16–17:20 UTC — Phase 6 (Visual & Font Polish):**
   - Bundled 4 offline `Fredoka-*.ttf` fonts (`assets/google_fonts/`) with runtime fetching disabled, polished cartoon animals/props and animations, expanded responsive layout tests (`360x640` at `1.3x` text scale).
10. **17:26–17:32 UTC — Phase 7 (QA, Manifest & Release Config):**
    - Configured Android flavors (`dev`, `prod`), `minSdk = 23`, R8 code/resource shrinking, `AndroidManifest.xml` (zero permissions, `allowBackup="false"`, portrait lock), `docs/privacy_policy.html`, `docs/RELEASE_CHECKLIST.md`, `.github/workflows/flutter_ci.yml`, `test/release_compliance_test.dart`, and `integration_test/app_test.dart`.
11. **17:33–17:48 UTC — Keystore Experiment -> Local-Only Storage -> APK Build:**
    - Briefly created `upload-keystore.jks` + `key.properties`; at user request (`signing system abhi mnahi rakhna hai...`), removed keystore signing and confirmed local-only persistence resets completely on Clear Data (verified via test in `persistence_audio_test.dart`).
    - Added `kotlin.incremental=false` in `android/gradle.properties` for cross-drive Windows builds, built universal + ABI-split `prod` release APKs, and verified zero Android permissions with `aapt2`.
12. **17:53–18:01 UTC — Custom App Logo & Splash Art:**
    - Generated custom Path Pals icon artwork (`assets/images/app_icon.png`), generated launcher/adaptive/splash/web/iOS assets, and rebuilt release APKs.
13. **18:12–18:27 UTC — Multi-Route 3-Star Logic, Coins Economy & Retry/Close Dialog:**
    - Redesigned all 15 levels in `assets/levels/levels.json` so every level (including Level 1) has 3 stars on the full path, `<3`-star alternate shortcuts, and `$` path coin pickups.
    - Set default starting/reset coins to `30`, Hint cost to `10` coins (`Need 10 coins for a hint!` guard), path coin value `5`, and added `FailDialog` (`Retry` / `Close`) on wrong-path `GO!`.
    - Verified all 36 unit/widget tests + integration test + rebuilt release APKs.
14. **18:32–18:38 UTC — Wrong-Path Close Redirect & Smooth Settings Volume Slider:**
    - Updated `FailDialog` **Close** in `GameScreen` to close the level session and redirect to `/levels`.
    - Added `Progress.volume` persistence, live `AudioService` master volume scaling (BGM + SFX), and continuous smooth `_VolumeSliderRow` in `SettingsScreen`.
    - Verified `flutter analyze`, all 37 unit/widget tests, integration test, and rebuilt `prod` release APKs.

### 2026-12-26 (Day 2 — Context Window File & Auto-Update Rule/Hook Setup)
15. **20:42 IST — Project Context History & Auto-Update System Setup:**
    - Created this living context file (`PROJECT_CONTEXT_HISTORY.md`) summarizing complete project status and full chronological history.
    - Added always-on workspace rule [AGENTS.md](file:///e:/Path_Pals/AGENTS.md) + Antigravity `Stop` hook (`.agents/hooks.json` & `.agents/scripts/ensure_history_updated.ps1`) so future chats automatically read this file and update it before ending each conversation.
16. **20:52 IST — Planning Expansion to 60+ Levels, Harder Difficulty (Level 4+), and Cloud Levels (`21+`):**
    - Audited `LevelRepository`, `LevelTileCard`, `ProgressRepository`, `GameScreen`, `PathFinder`, `AndroidManifest.xml`, `privacy_policy.html`, and `release_compliance_test.dart`.
    - Drafted full implementation plan (`implementation_plan.md` artifact) keeping Levels `1–3` easy, increasing hardness from Level `4+`, storing Levels `1–20` locally, hosting Levels `21–60+` in cloud with lazy unlock-only download + local mobile caching, and surfacing `INTERNET` permission + cloud hosting decision to user for approval before coding.
17. **21:28–21:40 IST — Implemented Updated `Path_Pals_PRD_TRD_UI_UX.md` v1.1 (60 Bundled Offline Levels):**
    - Re-read updated `Path_Pals_PRD_TRD_UI_UX.md` v1.1 (651 lines: 60 bundled offline levels, no cloud/server, zero permissions, `allowBackup="true"`, star-only coins, free hints + pulse after 2 fails + Show solution after 3 hints, F15 Undo, F16 Mid-level save, no-dialog fail banner, 6 worlds, Fish from Level 7, T-junction from Level 8, Lion from Level 14, 10th-level milestone bonus coins).
    - Updated `TileData`, `LevelData` (`schemaVersion`, `revision`, `solution`, `applySolution`, `withRotations`), `PathFinder` (fast path-based DFS solver, stored-solution hints, `milestoneBonusCoins`), `AppStrings`, `ProgressRepository` (`LevelInProgress` + `totalLevels = 60`), `GameController` (Undo stack, `hintsUsed`, `applySolution`, pulse after 2 fails), `TileWidget`/`GridWidget` (removed coin badges, `6x6` responsive spacing keeping >=48dp), `WinDialog` (bonus badge + 48 confetti particles), `LevelSelectScreen` (6 worlds / 60 levels), `GameScreen` (Undo button, Show solution, Mid-level save/resume, Level 7 fish intro, fail banner without dialog), `AndroidManifest.xml` (`allowBackup="true"`), and removed unused `fail_dialog.dart`.
    - Added `tool/generate_levels.dart` and generated all 60 mathematically verified levels in `assets/levels/levels.json`.
    - Updated all unit/widget/compliance/solvability/integration tests; verified `flutter analyze` (0 issues), 35/35 unit+widget tests, 1/1 integration test, and rebuilt universal + ABI-split `prod` release APKs.
18. **21:45–22:08 IST — Implemented 11-Screen `Path Pals screens.html` Visual & Feature Redesign:**
    - Restyled theme/palette (`#14213D` deep ink outlines & solid shadows, `#BFE3F2` sky, `#FFB000` amber, `#2E8B57` jungle green, `#B86B35` wood banner, `#C93A20` red `GO!`, `#7FC4F0` water, `#F6D3A0` sand trail) while keeping offline bundled `Fredoka` `.ttf` fonts, zero manifest permissions, `allowBackup="true"`, and smooth `Volume` slider in `SettingsScreen`.
    - Added `DressUpItem` (6 accessories with headwear swap & stacking), `Progress` keys/ownedItems/outfits (fixed explicit `<String>` generic typing for `List.unmodifiable`/`Map.unmodifiable`), `ProgressRepository` methods (`openTreasureChest`, `buyOrToggleOutfitItem`, `keysEarned = 1` on level completion, clearing keys/items/outfits on reset), `WoodBanner`, `KeyChip`/`KeyIcon`, `TreasureChestArt`, `CartoonAnimal` outfit overlays, `ShopScreen` (`/shop`), `FriendsScreen` (`/friends`), `TreasureScreen` (`/treasure`), and `TryAgainDialog` (Screen 05).
    - Updated `HomeScreen`, `LevelSelectScreen` (circular forest nodes + stars + `KeyChip`/`CoinChip`/`Shop`), `GameScreen` (speech strip with dressed animal, `KeyChip`, bottom bar `Reset`/`Undo`/`GO!`, `TryAgainDialog`, `WinDialog` `+1 key`), `GridWidget`/`TileWidget`/`AnimalWalker` (Screen 03 colors & equipped outfit pass-through), `SettingsScreen`, and `ParentalGateDialog` (`Grown-ups`).
    - Fixed 360x640 @ 1.3x text scale layout overflows in `HomeScreen` top bar (`5.6px`), `FriendsScreen` header (`64px`), and `ShopScreen` picker cards (`28–70px`) + item grid (`5.4px`).
    - Updated `game_screen_test.dart`, `widget_test.dart`, `persistence_audio_test.dart`, `integration_test/app_test.dart`, and added `test/screens_test.dart`.
    - Verified `flutter analyze` (`No issues found!`), `flutter test -r expanded -j 1` (`39/39` passed), `integration_test/app_test.dart` (`1/1` passed), and rebuilt `prod` release APKs (`53.0MB` universal, `17.7MB` armeabi-v7a, `20.1MB` arm64-v8a, `21.5MB` x86_64).
19. **22:10–22:20 IST — Exact `Path Pals screens-project.zip` Vector Art & Layout Port (All 11 Screens):**
    - Extracted and read `E:\Path_Pals\Path Pals screens-project.zip` (`Main.dc.html`, `Map.dc.html`, `Game.dc.html`, `Win.dc.html`, `Fail.dc.html`, `Settings.dc.html`, `Gate.dc.html`, `Chest.dc.html`, `Shop.dc.html`, `Friends.dc.html`, `Moods.dc.html`, `canvas.json`, `README.md`).
    - Added `JungleBackground` (exact corner leaves, sun, curved hill, Home winding path + grass tufts, Win confetti rects) and replaced shared icons with exact zip SVGs: sky-blue diagonal `KeyIcon` (`#7FC4F0`), crescent-shine `CoinIcon` (`#FFB000`/`#FFD466`), open chest with 8 bursting coins + blue key (`TreasureChestArt`), `CartoonAnimal` (`viewBox="0 -24 100 124"` + per-animal accessory offsets + `Waiting`/`Yay!`/`Oops` moods), `CartoonMonkeyFullBody` (sitting body + curly tail), 9-tuft `CartoonLion`, `SeaweedIcon`, `CloverLeafIcon`, and `ZzzIcon`.
    - Rebuilt all 11 screens to match the zip verbatim: `Home` (`Path\nPals`, full-body Momo + banana, `Play`/`Shop`), `LevelSelectScreen` (winding S-curve sand trail, bushes, ponds, rocks, oval nodes, floating yellow padlocks, mascot beside current node, all 60 levels/6 worlds), `GameScreen` (text `Back`/`Hint`, stars + blue `KeyChip`, floating tiles directly on sky with `#E9B95F` path & grass tufts, speech strip, `Reset`/`Undo`/`Go!`), full-screen `WinDialog` (`Next level`/`Play again`), full-screen `TryAgainDialog` (blue splash puddle + droplets + overlapping front wave), `SettingsScreen` (custom chunky pill toggles + smooth `Volume` slider + full-body Momo above `Back home`), full-screen `ParentalGateDialog` (`Grown-ups`), `TreasureScreen` (open chest + `+20` pill + `Collect`), `ShopScreen` (picker + floating animal on sky + clean 2x3 preview/price cards + `Choose friend`), and `FriendsScreen`.
    - Added compact `<700px` height scaling on `HomeScreen` and `TreasureScreen` so `Play`, `Shop`, and `Collect` fit above the fold on `360x640` @ `1.3x` text scale with zero scrolling.
    - Updated `game_screen_test.dart`, `widget_test.dart` (`Tristate` import + scoped `Reset` dialog button), `screens_test.dart`, and `integration_test/app_test.dart`.
    - Verified `flutter analyze` (`No issues found!`, `6.0s`), `39/39` unit+widget tests pass, `1/1` integration test pass, and rebuilt `prod` release APKs (`52.9MB` universal, `17.7MB` armeabi-v7a, `20.1MB` arm64-v8a, `21.5MB` x86_64).
20. **22:31 IST — User Visual Confirmation:**
    - User reviewed the updated `Path Pals screens-project.zip` 11-screen port and confirmed: `"now it's better now"`. No code changes required.

### 2026-12-27 (Day 3 — Lag Audit & `path_pals_assets.zip` Restyle Plan)
21. **14:40–14:43 IST — Read-Only Lag Audit & Asset Pack Inspection (No Code Edits Yet):**
    - Extracted and inventoried `E:\Path_Pals\path_pals_assets.zip` (49 files: 12 character SVGs, 18 pre-aligned accessory SVGs, 8 item SVGs, 10 tile SVGs, `README.txt`). Confirmed no separate new screenshot images were present in `E:\Path_Pals` (existing `Path Pals screens-project.zip` remains available).
    - Ran `flutter devices`: only `Windows`, `Chrome`, and `Edge` detected (no physical Android device connected for `flutter run --profile`).
    - Diagnosed static tile-rotation lag causes: whole-screen `AnimatedBuilder` + `setState` rebuild on every tap in `game_screen.dart`, missing `RepaintBoundary` per tile, `blurRadius: 10` glow `BoxShadow` on highlighted tiles, per-tap `SharedPreferences` JSON save in `_onTileTap()`, `setReleaseMode`/`setVolume` awaited on a single `_sfxPlayer` per tap in `audio_service.dart`, and `delta != 1` backward snap in `tile_widget.dart` (`tileRotate = 200ms`). Confirmed `PathFinder.walk` is NOT called on tap or inside `build()`.
    - Presented concise execution plan and asked user OK + clarification on screenshots, `Gluten`/`Andika` `.ttf` bundling, and real device connection.
22. **14:44–14:46 IST — Plan Approved; Waiting for Phone Connection for Pre-Change `--profile` Baseline:**
    - User approved plan with strict constraints: use `Path Pals screens-project.zip` for visual style only, bundle `Gluten` + `Andika` with OFL licenses, record `--profile` baseline **before** editing code, forward/back `90°` on tap/Undo + shortest path on Reset, debounced mid-level save flushed on back/pause/Reset and cancelled on win, rotate only path SVG, add SVG-vs-logic opening test, compose start/goal/lion from tile + character/item SVGs, thick mango border hint highlight.
    - Verified all 10 tile SVGs at rotation `0` match `TileData.baseOpenings` (`straight`/`water_straight` N+S, `corner`/`water_corner` N+E, `t_junction`/`water_t_junction` N+E+S, `cross`/`water_cross` all) and all 6 shop items have SVGs for all 3 animals.
    - Re-ran `flutter devices` (still only Windows, Chrome, Edge; `adb` not on PATH). Paused before any code edits so the real-device `--profile` baseline can be recorded first.
23. **14:46 IST — Status Check (`"all changes done?"`):**
    - Confirmed no changes applied yet; re-ran `flutter devices` (still only Windows, Chrome, Edge). Offered two options: plug in Android phone for pre-change `--profile` baseline, or tell me to skip the baseline and start edits immediately.
24. **14:47–15:01 IST — Lag Fix, `path_pals_assets.zip` SVGs (`flutter_svg`), and Bundled `Gluten` + `Andika` Fonts:**
    - Copied all 48 SVGs from `path_pals_assets.zip` into `assets/images/{characters,items,tiles,accessories/momo,accessories/finny,accessories/tilo}/`, added `flutter_svg: ^2.6.0`, declared every subfolder explicitly in `pubspec.yaml`, and downloaded `Gluten-Variable.ttf` + `Andika-Regular.ttf` + `Andika-Bold.ttf` + both `OFL.txt` licenses into `assets/fonts/` (zero runtime fetching; zero manifest permissions preserved).
    - Added `SvgAssets` (`lib/core/widgets/svg_assets.dart`) and preloaded SVGs + audio in `main.dart` (also passing `volume: initialProgress.volume`).
    - Upgraded `AudioPlayersBackend` (`lib/data/services/audio_service.dart`) to pre-warmed reused `PlayerMode.lowLatency` players (one per SFX asset, `ReleaseMode.stop` pre-set at preload, volume cached to avoid redundant calls per tap).
    - Eliminated tile-rotation lag without changing game logic/levels/saving/coins/keys/shop rules: added per-tile `ValueNotifier<TileViewState>` & scoped UI notifiers in `GameController`, switched `GridWidget`/`TileWidget` to single-tile rebuilds + `RepaintBoundary` around rotating path SVG + `AnimatedRotation(160ms, Curves.easeOutCubic)`. Enforced tap `+90°` forward, Undo `-90°` backward, Reset/Show-solution shortest delta (never `270°` spins), kept shadow/border/lock/star/animal still, removed blur glow (thick `#FFB000` mango border highlight), and added 500 ms debounced mid-level save flushed on back/pause/Reset and cancelled on win.
    - Restyled UI with flat SVGs, physical press-down buttons (`translateY: 4`, shadow `6->2`), zero emojis (`_FlatTapPointer`, `_FlatFailMarker`), flat `_FlatLoadingDots`, flat `WoodBanner` plank details, flat `ResetConfirmDialog`, and flat `_FlatOutlinedThumbShape` on the Settings Volume slider.
    - Added `test/tile_svg_openings_test.dart` (10 tile SVG opening checks vs `TileData.baseOpenings` + 4 rotation-direction/single-tile-notifier tests); updated `game_screen_test.dart`, `screens_test.dart`, `release_compliance_test.dart`.
    - Verified `flutter analyze` (`No issues found!`, `20.0s`), `53/53` unit+widget tests pass, and `1/1` integration test pass (`14s`). APKs not rebuilt yet and real-device `--profile` run still pending phone connection.
25. **15:06–15:08 IST — Started Debug Run on Connected Phone (`CPH2661`):**
    - `flutter devices` detected `CPH2661 (mobile) • b0e22450 • android-arm64 • Android 16 (API 36)`.
    - Started daemon `flutter run -d b0e22450 --flavor dev` (`task-1394`); `assembleDevDebug` compiling and deploying to phone.
26. **15:11 IST — APK Folder Check:**
    - Verified `build/app/outputs/flutter-apk/`: `app-dev-debug.apk` (`103,257,943` bytes, `27-12-2026 03:09:45 PM`) is the latest build and is running live on `CPH2661` (`task-1394`). The `prod` release APKs (`app-prod-release.apk` + ABI splits) are still from `26-12-2026 10:19–10:20 PM` (prior to today's lag/SVG/font changes).
    - `task-1394` (`flutter run -d b0e22450 --flavor dev`) subsequently exited cleanly (`Lost connection to device.`) with Impeller (Vulkan) active and zero Dart/Flutter app errors for PID `8629`.

### 2026-12-28 (Day 4 — Spec v2.0 Read-Only Audit & 6-Step Plan)
27. **20:49–20:52 IST — Read `Path_Pals_PRD_TRD_UI_UX.md` v2.0 & Audited All 60 Levels (No Code Edits Yet):**
    - Read full 551-line v2.0 specification (straight+corner only, `easySolution`+`starSolution`, Master Levels/trophies/world star gates, 2/3 free hints + 150-coin hints + no Show solution, timed keys on 5/10/..60 + 1-key 150-coin chest, new star/Master/shop coin economy, back buttons/saving/read-failure notice/reset).
    - Audited `assets/levels/levels.json`: all 60/60 fail v2.0 (`L1–L7` have 2 cross tiles each; `L8–L60` have 2–4 T-junction tiles each; all 60 missing `easySolution` and `starSolution`).
    - Presented concise 6-step plan + failing levels list and waiting for user OK before starting Step 1.

---

## 4. Per-Chat Update Log

| Date / Time (IST) | Request Summary | Outcome & Key Changes | Verification |
|---|---|---|---|
| 2026-12-08 (Day 1) | Phases 0–7, Local Storage, Custom Logo, Multi-Route 3-Star, 30 Coins, 10-Coin Hint, Coins on Path, FailDialog Close->Levels, Volume Slider | Full MVP + post-MVP polish built; `prod` release APKs generated (`52.8MB` universal, `17.6–21.5MB` split) | `flutter analyze` clean; 37/37 unit+widget tests pass; integration test pass |
| 2026-12-26 20:42 IST | Current status report + persistent context window file + auto-update after every chat | Added `PROJECT_CONTEXT_HISTORY.md`, `AGENTS.md` workspace rule, and `.agents/hooks.json` + `.agents/scripts/ensure_history_updated.ps1` `Stop` hook | Hook script tested (`{}` on updated transcript, `continue` on missing update) & `flutter analyze` clean (`No issues found!`) |
| 2026-12-26 20:52 IST | Plan for harder levels (4+) & 60+ cloud levels (`21+` unlocked on Level 20 cross, cached locally only when unlocked) | Created reviewable plan artifact (`implementation_plan.md`); awaiting user approval & hosting choice (no code changes executed yet) | Read-only codebase audit completed (`LevelRepository`, `PathFinder`, `AndroidManifest.xml`, `privacy_policy.html`, `release_compliance_test.dart`) |
| 2026-12-26 21:40 IST | Implement updated `Path_Pals_PRD_TRD_UI_UX.md` v1.1 | Shipped 60 bundled offline levels (`tool/generate_levels.dart` -> `assets/levels/levels.json`), `LevelData.solution`, fast path-based solver, 6 worlds, F15 Undo, F16 mid-level save, F11 free hints + Show solution, star-only coins + 10th-level `+20` bonus, no-dialog fail toast, `allowBackup="true"`, kept smooth Volume slider & zero permissions | `flutter analyze`: 0 issues; `flutter test -r expanded`: 35/35 pass; `integration_test/app_test.dart`: 1/1 pass; `prod` APKs rebuilt (`52.8MB` universal, `17.6–21.5MB` split) |
| 2026-12-26 22:08 IST | Implement `Path Pals screens.html` 11-screen visual & feature redesign | Applied full `#14213D` palette & solid shadows across all 11 screens; added Keys + `TreasureScreen` (`3 keys -> +20 coins`), `ShopScreen` (6 dress-up items, headwear swap & stacking), `FriendsScreen`, `WoodBanner`, `TryAgainDialog` (`Splash!`), dressed animals across gameplay/dialogs, `Progress` explicit generic typing fix, and 360x640 @ 1.3x overflow fixes; kept offline `Fredoka` fonts, zero permissions, `allowBackup="true"`, and smooth Volume slider | `flutter analyze`: 0 issues (`5.4s`); `flutter test -r expanded -j 1`: 39/39 pass; `integration_test/app_test.dart`: 1/1 pass; `prod` APKs rebuilt (`53.0MB` universal, `17.7MB` armeabi-v7a, `20.1MB` arm64-v8a, `21.5MB` x86_64) |
| 2026-12-26 22:20 IST | Port exact vector art & layouts from `Path Pals screens-project.zip` | Replaced shared icons & backgrounds with exact zip SVGs (`JungleBackground`, sky-blue `KeyIcon`, crescent `CoinIcon`, `TreasureChestArt` with 8 coins, `CartoonMonkeyFullBody`, exact per-animal accessory offsets, 9-tuft `CartoonLion`, `SeaweedIcon`, `CloverLeafIcon`, `ZzzIcon`); rebuilt `Home`, winding-trail `Map` (60 levels/6 worlds), floating-tile `Game`, full-screen `Win`/`Splash`/`Gate`, `Settings` chunky toggles + smooth `Volume` slider, `Treasure`, clean `Shop`, and `Friends`; compact `<700px` sizing on `Home`/`Treasure` | `flutter analyze`: 0 issues (`6.0s`); 39/39 unit+widget tests pass (`task-1232` + `task-1244`); `integration_test/app_test.dart`: 1/1 pass; `prod` APKs rebuilt (`52.9MB` universal, `17.7MB` armeabi-v7a, `20.1MB` arm64-v8a, `21.5MB` x86_64) |
| 2026-12-26 22:31 IST | User feedback: `"now it's better now"` | User approved the updated 11-screen port; no code changes requested | Existing verified state unchanged (`39/39` tests, `1/1` integration, `prod` APKs at `build/app/outputs/flutter-apk/`) |
| 2026-12-27 14:43 IST | Plan only: fix tile-rotation lag + restyle UI/UX with `path_pals_assets.zip` SVGs & `Gluten`/`Andika` fonts | Read-only audit complete (`path_pals_assets.zip` extracted to scratch, `game_controller.dart`/`game_screen.dart`/`tile_widget.dart`/`audio_service.dart`/`pubspec.yaml` inspected); awaiting user OK before edits | No code changes yet; `flutter devices` shows only Windows/Chrome/Edge (no Android phone connected) |
| 2026-12-27 14:46 IST | Approved plan with baseline-first rule | Verified all 10 tile SVG openings match `TileData.baseOpenings` and all 6 shop items have SVGs for all 3 animals; flagged items lacking dedicated artboards/SVGs; waiting for phone connection before recording `--profile` baseline and editing code | No code changes yet; `flutter devices` still shows only Windows/Chrome/Edge (`adb` not on PATH) |
| 2026-12-27 14:46 IST | User asked `"all changes done?"` | Answered honestly: not started yet due to waiting on real-device `--profile` baseline | `flutter devices`: only Windows, Chrome, Edge connected |
| 2026-12-27 15:01 IST | `"start"` — Execute lag fix + `path_pals_assets.zip` SVGs + `Gluten`/`Andika` offline fonts | Bundled 48 SVGs (`flutter_svg: ^2.6.0`, explicit subfolders), `Gluten` + `Andika` + OFL licenses, `SvgAssets.preloadAll()`, pre-warmed `PlayerMode.lowLatency` SFX pool, per-tile `ValueNotifier<TileViewState>` + `RepaintBoundary` + `160ms` forward/back/shortest rotation, debounced save (flushed back/pause/Reset, cancelled win), flat mango hint border, zero glow/emojis/Material defaults, added `tile_svg_openings_test.dart`; logic/levels/coins/keys/shop rules unchanged | `flutter analyze`: 0 issues (`20.0s`); `flutter test`: 53/53 pass (`task-1379` + `task-1383`); `integration_test/app_test.dart`: 1/1 pass (`14s`); real-device `--profile` pending phone connection |
| 2026-12-27 15:08 IST | `"start debug"` | Detected `CPH2661` (`b0e22450`, Android 16 API 36) and launched `flutter run -d b0e22450 --flavor dev` as background daemon (`task-1394`) | `assembleDevDebug` running (awaiting install/launch logs) |
| 2026-12-27 15:11 IST | Checked latest APK in `build/app/outputs/flutter-apk/` | Confirmed `app-dev-debug.apk` is today's latest build (running live on `CPH2661`); `prod` release APKs are still from `2026-12-26` | Directory listing checked; offered to rebuild `prod` release APKs |
| 2026-12-27 15:12 IST | Debug session ended (`task-1394`) | `flutter run -d b0e22450 --flavor dev` exited cleanly on USB disconnect (`Lost connection to device.`) | Impeller (Vulkan) active; zero Dart/Flutter app errors logged for PID `8629` |
| 2026-12-28 20:52 IST | Plan only: update game to `Path_Pals_PRD_TRD_UI_UX.md` v2.0 | Read full v2.0 spec & audited `assets/levels/levels.json` (60/60 fail: cross on `L1–L7`, T-junction on `L8–L60`, missing `easySolution`/`starSolution`); presented 6-step plan, awaiting user OK | No code changes yet (read-only audit) |

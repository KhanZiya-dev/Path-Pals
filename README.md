# Path Pals

Offline, ad-free casual path-rotation puzzle game for kids (ages 4–9), built with Flutter.

> *"Rotate the tiles, build the path, get your animal friend to its food!"*

## Features

- **60 Offline Levels across 6 Worlds:** Jungle, Garden, River, Canyon, Lion Hills, and Champion Island — every level ships inside the app (`assets/levels/levels.json`), with no server or internet required.
- **3 Playable Animal Friends + Hazard:**
  - **Momo** (monkey) — walks on land only → banana
  - **Finny** (fish) — swims in water only → seaweed
  - **Tilo** (tortoise) — walks on land and water → lettuce
  - **Leo** (lion) — sleeping hazard to route around
- **Winning Is Easy, 3 Stars Is the Challenge:**
  - Straight and corner tiles only (no T-junctions or cross tiles), so only one route exists from Start at a time.
  - Every level places 1 star on the tile just before the Goal (every solvable route collects at least 1 star; the easy route collects exactly 1) and 2 stars on the 3-star detour.
  - Stars earned equal only the stars actually collected on the walked route (`0–3`).
- **Master Levels & Trophies:** Levels `10, 20, 30, 40, 50, 60` feature a Master intro, Bronze/Silver/Gold upgrade-only trophies, a 6-slot Trophies screen, and a one-time `+500` coin reward.
- **Timed Keys & Treasure Chest:** Levels `5, 10, …, 60` award 1–2 keys once when beaten within the time limit (hourglass indicator, no countdown digits). Spend `1` key to play the animated chest unlock and earn `+150` coins.
- **Dress-Up Shop & Friends:** Spend earned coins on 6 accessories (`Flower` 100, `Glasses` 700, `Bow tie` 1000, `Cap` 1500, `Party hat` 2200, `Crown` 3000) shared across Momo, Finny, and Tilo, with live outfits across screens.
- **Hints, Undo, Reset & Resume:**
  - `2` free hints on levels `1–10`, `3` free hints on levels `11–60`, then `150` coins with a Yes/No confirmation.
  - Undo reverts recent rotations without crossing past a hint; Reset shows a confirmation popup (`Cancel` / `OK`) and restores every tile (including hinted tiles) to start without refilling free hints.
  - Mid-level progress saves automatically and resumes cleanly after reopening the app.
- **Kid-Safe & Private by Design:**
  - Zero Android permissions in `v1.0` (`<uses-permission>` free).
  - No ads, no accounts, no tracking, no runtime font downloads.
  - `android:allowBackup="true"` keeps progress backed up via Android Auto Backup.
  - Grown-ups math gate + confirmation protects **Reset progress** (sound/music/volume settings stay intact).
  - Continuous background music across all screens (`AndroidAudioFocus.none` on SFX players so taps never pause BGM).
- **Accessible & Smooth:**
  - Flat picture-book SVG art with thick `#14213D` outlines, bundled **Gluten** & **Andika** fonts (`OFL` licensed), zero gradients/glow/emoji.
  - Respects system reduce-motion settings on reward animations.
  - Single-tile `RepaintBoundary` + `AnimatedRotation` (`160 ms`) for lag-free tile taps.
  - Tested on `360×640` at `1.3×` text scale.

## Tech Stack

- **Framework:** Flutter (Dart 3+)
- **State Management:** Riverpod (`flutter_riverpod`)
- **Navigation:** `go_router`
- **Persistence:** `shared_preferences`
- **Audio:** `audioplayers`
- **Graphics & Effects:** `flutter_svg`, `confetti`
- **Fonts:** Bundled `Gluten` and `Andika` (no runtime fetching)

## Project Structure

```text
lib/
  main.dart                 # Preloads SVGs, audio, and local progress
  app.dart                  # Theme, GoRouter routes, lifecycle audio, overlays
  core/                     # Theme, constants, config (TEST_UNLOCK), shared flat SVG widgets
  data/                     # Models, repositories, StorageService, AudioService
  game/                     # PathFinder engine, GameController, board & tile widgets
  features/                 # Home, Level Select, Game, Win/Fail, Treasure, Trophies, Shop, Friends, Settings
assets/
  levels/levels.json        # 60 validated v2.0 offline levels
  images/                   # 54 active flat SVGs (characters, accessories, items, tiles, chest, trophies)
  audio/                    # 12 offline WAV files (gameplay SFX, reward SFX, looping BGM)
  fonts/                    # Bundled Gluten & Andika fonts + OFL license files
tool/
  validate_levels.dart      # Offline validator for schema, dual routes, stars, taps, hazards
  generate_v2_levels.dart   # Pure-Dart v2.0 level generator
test/                       # 15 unit & widget test files (85 tests)
integration_test/           # End-to-end Home -> Level 1 -> Win -> Level 2 test
docs/                       # Privacy policy & release checklist
```

## Getting Started

### Prerequisites
- Flutter SDK (stable) with Dart 3+
- Android SDK (API 23+ target/minSdk configured; flavors: `dev`, `prod`)

### Run Locally
```bash
flutter pub get
flutter run --flavor dev
```

### Debug Test-Unlock Mode (non-release builds only)
Opens all 60 levels on the map for QA without modifying saved stars, coins, keys, or unlocks:
```bash
flutter run --flavor dev --dart-define=TEST_UNLOCK=true
```
Impossible to enable in release builds (`!kReleaseMode`).

### Validate, Analyze & Test
```bash
dart run tool/validate_levels.dart
flutter analyze
flutter test
flutter test integration_test/app_test.dart -d flutter-tester -r expanded
```

### Build Release APKs
```bash
flutter build apk --release --flavor prod
flutter build apk --release --flavor prod --split-per-abi
```

## Release Compliance & Docs
- [Privacy Policy](docs/privacy_policy.html)
- [Release Checklist](docs/RELEASE_CHECKLIST.md)
- [Product & Technical Specification (v2.0)](Path_Pals_PRD_TRD_UI_UX.md)

## Fonts & Third-Party Licenses
- **Gluten** & **Andika** font families are bundled under the SIL Open Font License (`assets/fonts/Gluten-OFL.txt`, `assets/fonts/Andika-OFL.txt`).

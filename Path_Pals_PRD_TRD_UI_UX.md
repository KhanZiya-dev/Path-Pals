# Path Pals: Product & Technical Specification

**Version:** 2.0. 60 bundled levels, offline, ad-free at launch
**Platform:** Mobile (Android first, iOS later), built with Flutter
**Art style:** Flat, hand-drawn picture book (SVG)
**Language:** English

---

## Table of Contents

1. Product Overview
2. PRD (Product Requirements)
3. Game Design
4. TRD (Technical Requirements), including 4.13 Installation & Distribution
5. UI Specification
6. UX Specification
7. Assets List
8. Roadmap
9. Risks & Open Questions
10. Monetization (Ads, from v1.1)

---

## 1. Product Overview

**Path Pals** is a casual puzzle game for kids (ages 4 to 9). A cute animal wants to reach its food. The child rotates path tiles to build a route, then taps **"Go!"** and watches the animal walk. Right path: celebration. Wrong path: a funny (never scary) fall.

**One-line pitch:** *"Rotate the tiles, build the path, get your animal friend to its food!"*

**Why it is unique**
- Each animal has different rules (monkey, fish, tortoise), so every level group feels new.
- Collectible stars encourage replay without pressure.
- Failure is funny, not frustrating.

---

## 2. PRD (Product Requirements)

### 2.1 Vision
A safe, joyful puzzle game that quietly teaches logic, spatial thinking and planning.

### 2.2 Target Audience
| Segment | Details |
|---|---|
| Primary users | Kids 4 to 9 years |
| Secondary users | Parents who install and supervise |
| Language | Simple English, mostly icon-driven |

### 2.3 Goals
- Teach path planning and spatial reasoning in a playful way.
- Session length of 5 to 10 minutes, with levels under 2 minutes each.
- Very little reading required to play (art and animation first).

### 2.4 Non-Goals (MVP)
- No multiplayer, no online login, no ads, no in-app purchases in v1.0 (kid-safe ads are planned for v1.1, see section 10).
- No level editor.
- No server, backend or cloud levels. All 60 levels ship inside the app.

### 2.5 Features
| ID | Feature | Priority |
|---|---|---|
| F1 | Home with Play, Shop, Settings, coins, keys, player title | P0 |
| F2 | Level map (winding trail), 60 levels, stars, locks | P0 |
| F3 | Game screen: rotate tiles, Go, Reset, Undo, Hint | P0 |
| F4 | Animal walk with win and "Try again" screens | P0 |
| F5 | Stars, coins, keys, treasure chest | P0 |
| F6 | Master Levels and trophies | P0 |
| F7 | Dress-up shop (Momo, Finny, Tilo) | P0 |
| F8 | World locks by stars | P0 |
| F9 | Progress saving and mid-level resume | P0 |
| F10 | Settings: sound, music, reset progress behind grown-ups gate | P0 |
| F11 | Smooth installation: Play Store, verified developer, no permissions | P0 |
| F12 | Kid-safe ads with on/off flag (v1.1) | P2 |

### 2.6 Success Metrics
| Metric | Target |
|---|---|
| Level 1 completion rate | above 95% |
| Levels 4 to 10 completion rate | 80% or more |
| Levels 11 to 20 completion rate | 65% or more |
| Levels 21 to 60 completion rate | above 50% |
| Average session length | 5 to 10 min |
| Day-1 retention | above 35% |
| Crash-free sessions | above 99% |

### 2.7 Child Safety & Compliance
- No ads in v1.0; no third-party analytics that track individuals, no personal data collected.
- Comply with Google Play **Families Policy** and COPPA principles.
- No external links without a parental gate.
- v1.0 collects and sends no data. Progress is stored on the device, and Android auto-backup is enabled so it survives a phone change.

---

## 3. Game Design

### 3.1 Core Loop
1. Child sees the grid (animal at Start, food at Goal).
2. Child taps tiles to rotate them 90° clockwise.
3. Child collects stars by routing through them.
4. Child taps **Go!**.
5. The animal walks along the connected path.
6. Success shows the win screen with 1 to 3 stars. Failure shows a funny fall and the child retries.

### 3.2 Tile Types
| Tile | Openings (rotation 0) | Notes |
|---|---|---|
| Straight | N and S | Land or water |
| Corner | N and E | Land or water |
| Empty | none | Dead tile |
| Rock | none | Obstacle, cannot be rotated |
| Lion (Leo) | none | Hazard, triggers the funny fail |
| Locked | any | Pre-set, cannot be rotated |
| Start / Goal | 1 opening | Fixed |

No T-junction or cross tiles, so only one route from Start can exist at a time. The animal walks exactly the route the player built.

### 3.3 Characters
| Character | Rule | Food | Levels |
|---|---|---|---|
| Momo (monkey) | Land only | Banana | 1 to 6, then mixed from 21 |
| Finny (fish) | Water only | Seaweed | 7 to 10, then mixed from 21 |
| Tilo (tortoise) | Land and water, slow; avoids rock and lion | Lettuce | 11 to 20, then mixed from 21 |
| Leo (lion) | Sleeping hazard, not playable | | from 14 |

Each has three moods: idle, happy, oops.

### 3.4 Stars
- Three stars per level, placed on detours.
- Stars earned = max(1, stars on the walked route).
- Best stars per level are saved.

### 3.5 Difficulty (60 Levels)
**Winning is easy, 3 stars is hard.** From level 4 every level has an easy route and a separate 3-star route:
- The shortest solution collects at most 1 star.
- Easy route taps are at most 60% of 3-star route taps.
- The first 2 tiles of the easy route start correctly rotated.
- No level starts solved.

| Levels | Grid | Locks | Hazards | Easy route taps | 3-star route taps (at least) |
|---|---|---|---|---|---|
| 1 to 3 | 3×3 to 3×4 | 0 to 1 | none | 2 to 4 | no minimum |
| 4 to 10 | 4×4 to 5×5 | 1 to 2 | 1 rock (from 5) | 5 to 8 | 9 to 14 |
| 11 to 20 | 5×5 to 5×6 | 2 to 3 | rocks, lion from 14 | 8 to 12 | 14 to 20 |
| 21 to 40 | 5×6 to 6×6 | 2 to 4 | 2 to 3 rocks, 1 to 2 lions | 10 to 14 | 17 to 24 |
| 41 to 60 | 6×6 | 3 to 4 | 2 to 3 lions | 12 to 16 | 20 to 27 |

A level that introduces something new (7, 11, 14) may be easier than the table.

### 3.6 Worlds, Locks and Master Levels
| World | Levels | Master Level | Total best stars needed to enter |
|---|---|---|---|
| Jungle | 1 to 10 | Jungle Master | 0 |
| Garden | 11 to 20 | Garden Master | 16 |
| River | 21 to 30 | River Master | 36 |
| Canyon | 31 to 40 | Canyon Master | 58 |
| Lion Hills | 41 to 50 | Lion Hills Master | 82 |
| Champion Island | 51 to 60 | Grand Champion | 108 |

- Entering a world also needs the previous Master Level completed. Show "Need X more stars". Never re-lock.
- A Master Level (10, 20 ... 60) is the hardest of its world, with a map badge and intro screen.

### 3.7 Trophies
- Master Level best stars: 1 = Bronze Player, 2 = Silver Player, 3 = Gold Player. Upgrades on replay, never downgrades.
- Home shows an overall title: Bronze 1, Silver 2, Gold 3, averaged over trophies won. 2.5+ Gold, 1.5+ Silver, else Bronze. Nothing before the first trophy.
- A Trophies screen has 6 slots.

### 3.8 Hints
- Free per level: 2 on levels 1 to 10, 3 on levels 11 to 60. No carry over, no hint rewards.
- After that each hint costs 150 coins, with a Yes/No confirmation.
- A hint fixes one tile: on the 3-star route if more of the player's tiles match it, otherwise on the easy route. That tile stays fixed through Undo and Reset.
- Reset, replay or restart never refills free hints. A hint that changes nothing is never used or charged.

### 3.9 Keys and Chests
- Only levels 5, 10, 15 ... 60, once per level, and only if won within the time limit.

| Level | 5 | 10 | 15 | 20 | 25 | 30 | 35 | 40 | 45 | 50 | 55 | 60 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Seconds | 60 | 90 | 90 | 120 | 150 | 180 | 150 | 180 | 210 | 240 | 210 | 240 |
| Keys | 1 | 2 | 1 | 2 | 1 | 2 | 1 | 2 | 1 | 2 | 1 | 2 |

- Small hourglass, no countdown. Starts on first tap, pauses in background, restarts on Reset. Elapsed time is saved with the in-progress level. Time out never fails the level.
- 1 key opens a chest worth 150 coins.

### 3.10 Coins and Shop
| Earned | Coins |
|---|---|
| Each new star | 20 |
| First 3 stars on a level | +40 |
| First completion of a Master Level | 500 |
| Chest | 150 |

No coins for replays without new stars, failing or opening the app.

| Item | Flower | Glasses | Bow tie | Cap | Party hat | Crown |
|---|---|---|---|---|---|---|
| Price | 100 | 700 | 1000 | 1500 | 2200 | 3000 |

- Total shop 8,500; maximum earnable 11,700.
- Pick a friend, then dress only that friend. A bought item is owned by all three. One head item at a time.
- Confirm every purchase, show a progress bar to the cheapest unowned item. No real money, daily rewards or countdown offers.
- New players start with 0 coins, 0 keys and no items.

---

## 4. TRD (Technical Requirements)

### 4.1 Tech Stack
| Area | Choice |
|---|---|
| Framework | Flutter (stable channel), Dart 3+ |
| State management | Riverpod (or Provider for simplicity) |
| Local storage | `shared_preferences` |
| Audio | `audioplayers` |
| Fonts | Gluten and Andika, bundled (no runtime download) |
| Art | `flutter_svg` |
| Animation | Flutter built-in (`AnimationController`, `AnimatedRotation`), optional `confetti` package |
| Navigation | `go_router` or Navigator 2 basics |
| Testing | `flutter_test`, `integration_test` |

### 4.2 Supported Platforms
- Android 6.0+ (API 23+), portrait orientation locked.
- iOS 13+ (post-MVP).
- Min screen: 360×640 dp, scales up to tablets.

### 4.3 Architecture
Layered, feature-first structure:

```
lib/
  main.dart
  app.dart                 # MaterialApp, theme, routes
  core/
    theme/                 # colors, text styles, theme data
    constants/             # sizes, durations, strings
    utils/                 # helpers
  data/
    models/                # Level, Tile, Animal, Progress
    repositories/          # LevelRepository, ProgressRepository
    services/              # StorageService, AudioService
  game/
    engine/                # path_finder.dart, game_controller.dart
    widgets/               # tile_widget.dart, grid_widget.dart, animal_walker.dart
  features/
    home/
    level_select/
    game/
    settings/
assets/
  levels/levels.json
  images/
  audio/
```

### 4.4 Data Models
```dart
enum TileType { straight, corner, empty, rock, lion, start, goal }
enum Terrain { land, water }
enum AnimalType { monkey, fish, tortoise }

class TileData {
  final TileType type;
  final Terrain terrain;
  final int rotation;     // 0 to 3, x 90 degrees clockwise
  final bool locked;
  final bool hasStar;
}

class Progress {
  final int highestUnlocked, coins, keys;
  final Map<int, int> bestStars, hintsUsed;
  final Set<int> keyLevelsClaimed, masterRewardsClaimed;
  final Set<String> ownedItems;
  final Map<String, List<String>> outfits;
  final bool soundOn, musicOn;
}
```

### 4.5 Level JSON
Each level stores `schemaVersion`, `id`, `revision`, `animal`, `rows`, `cols`, `tiles` (type, terrain, rotation, star, locked), and two solutions, `easySolution` and `starSolution`, used by hints and validation. All levels are in `assets/levels/levels.json`.

### 4.6 Core Game Logic

**Openings as bitmask:** N=1, E=2, S=4, W=8.
- Base openings: straight = N|S, corner = N|E.
- Rotation: rotate the bitmask clockwise `r` times.

**Path walk (BFS/DFS from Start):**
1. Begin at the Start tile and move through the opening direction.
2. For each step, the next tile must have the opposite opening (e.g., moving East requires the next tile to open West).
3. Check the animal rule (fish needs water, and so on).
4. If an obstacle (lion) is reached, trigger fail. A rock simply blocks the path.
5. If the Goal is reached, success.
6. If the path breaks, fail at that tile (the animal falls there).

The walker returns an ordered list of tile positions plus the result (`success`, `broken`, `blocked`, `hazard`), which drives the walk animation.

### 4.7 Level Validation
Runs offline in a script or CI, never on the device. For every level:
- Only straight and corner path tiles.
- Does not start solved.
- Both stored solutions work; the star solution collects 3 stars.
- No shorter solution collects more than 1 star (from level 4).
- Tap ratio, pre-rotated tiles, grid, locks and hazards follow 3.5.

### 4.8 Persistence
- Saves all `Progress` fields and the in-progress level (rotations, hinted tiles, elapsed time).
- Save coins, keys and hint counts immediately; save the grid debounced and on back, pause and Reset.
- Android auto-backup stays enabled (`android:allowBackup="true"`).
- Reset progress clears levels, stars, coins, keys, hint counts, trophies, items and outfits. Sound settings stay.

### 4.9 Audio
| Event | Sound |
|---|---|
| Tile tap/rotate | soft pop |
| Star collect | chime |
| Walk step | light footstep |
| Success | happy jingle |
| Fail | funny boing/splash |
| Background music | looped light tune (low volume) |

Audio preloaded at app start; music pauses when app goes to background.

### 4.10 Performance Targets
- 60 fps on mid-range Android (2 GB RAM).
- Cold start under 3 seconds.
- APK size under 30 MB.
- Use `const` widgets, avoid rebuilding the whole grid (rebuild only the tapped tile).

### 4.11 Testing Plan
| Type | Scope |
|---|---|
| Unit | rotation bitmask, path walker, star counting, progress repository |
| Widget | tile tap rotates, level grid renders, win dialog shows |
| Integration | home to level 1 to win to level 2 unlocked |
| Manual | test on 3 devices, with kids from the target age group |

### 4.12 Build & Release
- Flavors: `dev` and `prod`.
- Signed AAB for Play Store, Families category.
- CI (optional): GitHub Actions running `flutter analyze` and `flutter test`.

### 4.13 Installation & Distribution (Smooth Install)

**Why this matters:** New Android versions add friction for apps installed outside Google Play (unknown-source blocks, Play Protect warnings, and developer verification). Path Pals must install in as few taps as possible, with no scary warnings.

#### Distribution strategy
| Priority | Channel | Use |
|---|---|---|
| 1 | **Google Play Store** (Families category) | Main channel for all users |
| 2 | Play **Internal / Closed testing** tracks | Share a tester link before launch (installs through Play, no warnings) |
| 3 | Direct APK download (own website) | Fallback for a few testers only, not for the public |

> Recommendation: do not distribute the app by sending APK files over WhatsApp or other chat apps. Installing that way triggers warnings and may soon be blocked for unverified developers.

#### Developer verification (important, new rule)
- Google is rolling out **Android developer verification**. Apps from unverified developers can no longer be installed with a simple tap on certified Android devices.
- Timeline reported by Google and tech press: enforcement began **30 Sep 2026** in Brazil, Indonesia, Singapore and Thailand, with a **global rollout planned from 2027**.
- Unverified apps need an "advanced flow" (extra steps plus a waiting period of about 24 hours) or ADB from a computer.
- **Action:** register as a developer (Play Console account, which also covers verification) **before** the first public release, and register the app's package name and signing key.
- Always re-check the current rules at developer.android.com/developer-verification since dates may change.

#### Technical checklist for a smooth install
| Area | Requirement |
|---|---|
| Format | Upload an **Android App Bundle (.aab)**, not a raw APK |
| Signing | Enable **Play App Signing**; keep the upload keystore backed up safely (losing it blocks updates) |
| Package name | Final, unique `applicationId` (e.g., `com.yourstudio.pathpals`); never change after release |
| Target SDK | Always the **latest API level Play requires** (update yearly) |
| Min SDK | API 23 (Android 6.0) to cover old and new phones |
| Architecture | Include 64-bit (`arm64-v8a`); bundle handles per-device splits |
| 16 KB page size | Use a recent Flutter version and updated plugins so native libraries support 16 KB memory pages (required by Play for newer targets) |
| Permissions | **None in v1.0.** No internet, storage, location, camera or contacts permission in the manifest |
| Build type | Release build with R8 shrinking; no debug code; no suspicious third-party SDKs |
| Size | Under 30 MB download (installs fast, even on slow networks) |
| Dependencies | Only well-known packages; no ad or tracking SDKs in v1.0 |
| Updates | Increment `versionCode` every release; test update-over-install, not only fresh install |

#### Avoiding Play Protect warnings
- Publish via Play (best fix; Play-distributed apps are trusted by default).
- Keep a clean permission list and use no dynamic code loading.
- Sign every release with the same key.
- Never ask for "install unknown apps" or accessibility permissions.

#### Store listing requirements (kids app)
- Target age group selected, **Families Policy** compliance, content rating questionnaire completed.
- **Data safety form:** "No data collected, no data shared" for v1.0 (must be updated when ads are added).
- Public **privacy policy URL** (a simple one-page site is enough).
- Screenshots (phone), feature graphic, short and long description in English.
- Personal developer accounts may need a **closed testing period with a minimum number of testers** before production access. Check the current requirement in Play Console early so it does not delay launch.

#### First-launch experience (post-install)
- App opens straight to Home: **no login, no permission popups, no internet needed**.
- Works fully offline.
- Cold start under 3 seconds so it feels instant after install.

#### Install test matrix
| Test | Pass condition |
|---|---|
| Fresh install from Play internal testing link | Installs in under 3 taps, no warning |
| Install with Play Protect ON | No warning or block |
| Android versions 10, 12, 14 and latest | Installs and launches correctly |
| Low storage device (under 500 MB free) | Installs or shows a clear message |
| Update from the previous version | Progress and coins preserved |
| Uninstall and reinstall | Starts clean without crash |

---

## 5. UI Specification

### 5.1 Style
Flat picture book: thick ink outlines, hard bottom shadows, slightly uneven shapes. No gradients, glow, emoji or default Material look.

### 5.2 Colors
| Role | Hex |
|---|---|
| Ink (outline, text) | `#14213D` |
| Leaf | `#2E8B57` |
| Dirt path | `#E9B95F` |
| Mango | `#FFB000` |
| Tomato (Go) | `#C93A20` |
| Sky | `#BFE3F2` |
| Water | `#2F6FDE` |
| Wood | `#B86B35` |

### 5.3 Type and Components
- Gluten for headings and buttons, Andika for text. Minimum 16 sp.
- Buttons press down 4 dp on tap. Signs look like wooden boards. Popups use the same flat style.
- Touch targets at least 48 dp; grids must fit 360×640.

### 5.4 Screens
Home, Level map (winding trail), Master intro, Game, Win, Try again, Treasure chest, Dress up, Trophies, Settings, Grown-ups gate.

### 5.5 Motion
| Element | Duration |
|---|---|
| Tile rotate (path only; forward on tap, back on Undo) | 160 ms |
| Button press | 120 ms |
| Animal walk, per tile (tortoise 700 ms) | 400 ms |
| Win coin count and stars | 1.5 s |

---

## 6. UX Specification

### 6.1 Flow
```
Home -> Level map -> Game -> Win -> Next level / Map
                        \-> Try again -> Game / Map
Home -> Dress up, Trophies, Settings
```
Every screen except Home has a top-left back button and supports Android back. Leaving a game keeps its state.

### 6.2 Rules of Interaction
- Tap rotates a tile 90° clockwise. Locked tiles wiggle.
- Level 1 shows a pointing hand. New ideas (lock, water, lion, key timer) get a short picture demo.
- Failing has no penalty. No lives. Never say "Wrong" or "Game Over".
- Color is never the only signal.

### 6.3 Parental Controls
Reset progress needs a math question (for example 7 + 5) and a confirmation.

### 6.4 Edge Cases
| Case | Behavior |
|---|---|
| App closed mid-level | Resume |
| Storage read fails | Do not overwrite saved data; tell the player |
| Audio fails | Continue silently |
| Rapid tapping | Rotation always ends on the right angle |

## 7. Assets List
| Type | Items | Status |
|---|---|---|
| Characters | Momo, Finny, Tilo, Leo (idle, happy, oops) | SVG pack |
| Accessories | 6 items aligned for Momo, Finny, Tilo | SVG pack |
| Items and tiles | Coin, key, stars, lock, food, land and water tiles, rock | SVG pack |
| Trophies, chest, hourglass | Same flat style | To do |
| Walk animation, app icon, sounds, music | Check licenses | To do |
| Fonts | Gluten, Andika with OFL license files | To bundle |

---

## 8. Roadmap

| Phase | Scope | Estimate |
|---|---|---|
| **0. Setup** | Project, theme, folder structure, packages | 1 day |
| **1. Core UI** | Home, Level Select, Settings (static) | 2 to 3 days |
| **2. Game Engine** | Tile model, rotation, path walker, unit tests | 3 to 4 days |
| **3. Game Screen** | Grid UI, walk animation, win/fail flow | 3 to 4 days |
| **4. Levels** | Level generator, then design and test 60 levels | 7 to 10 days (rough) |
| **5. Persistence & Audio** | Save progress, sounds, music | 2 days |
| **6. Polish** | Cartoon art swap, animations, confetti, haptics | 3 to 5 days |
| **7. QA & Release** | Device testing, install test matrix, bug fixes, Play Store listing | 3 to 4 days |
| **7a. Developer account (start early)** | Play Console account, developer verification, closed testing setup, privacy policy page | Start in Phase 0 (runs in parallel) |

Post-MVP: kid-safe ads (v1.1), more animals and levels, iOS release, voiceover and extra languages.

---

## 9. Risks & Open Questions

### Risks
| Risk | Mitigation |
|---|---|
| Levels too hard or unsolvable | Automated solvability tests plus playtests with kids |
| Art still feels generic | Commission hand-drawn characters |
| Coin economy too slow or too easy | Playtest and tune prices |
| Performance on low-end phones | Keep animations light, test on a 2 GB device |
| Play Store Families policy rejection | Ad-free v1.0; follow section 10 for ads |
| Unsuitable ad reaches a child | G rating, category blocking, regular ad review |
| Install blocked or warned on new Android | Publish through Play, verify developer early, zero permissions in v1.0, signed AAB |
| Play Console account delays (verification, closed testing) | Open the account in Phase 0, not at release time |

### Open Questions
1. Is "Path Pals" the final app name? (Alternatives: Trail Buddies, Tile Trails, Critter Path)
2. Any additional languages planned after launch?
3. Will an illustrator redraw the characters before launch?
4. Do the timer and tap numbers suit real children?
5. Should a paid "Remove ads" option come with v1.1?

---

## 10. Monetization (Ads, from v1.1)

**v1.0 launches without ads.** Ads arrive in v1.1 or later.

### 10.1 Rules
- Ad network: **Google AdMob**, using only **Google Play Families self-certified** ad SDKs (including any mediation partner).
- Play Console target audience: children's age groups only.
- Every ad request: **child-directed treatment = true** and **max ad content rating = G**.
- **No personalized or interest-based ads**, no tracking, no advertising ID.
- Block unsuitable categories and advertisers in AdMob blocking controls. Exact "education and games only" targeting cannot be guaranteed.

### 10.2 Placement (our product rules)
- Only at natural breaks, after the win screen. Never during a puzzle.
- No ads on app launch, on Home, or before Level 6 is completed.
- At most one full-screen ad per 3 completed levels, and never twice within 3 minutes.
- Ads are clearly separate from game buttons and easy to close.
- If no ad loads (offline), continue silently. The game always works offline.
- Review the current Families ad format requirements before building.

### 10.3 Changes needed in v1.1
- Add the `INTERNET` permission (plus any the ad SDK merges in; review the final manifest).
- Update the Data safety form, privacy policy and store listing ("Contains ads").
- Add a build flag `ADS_ENABLED`; use test ad units during development.
- Legal check for COPPA and India's DPDP Act before release.

---

*End of document.*

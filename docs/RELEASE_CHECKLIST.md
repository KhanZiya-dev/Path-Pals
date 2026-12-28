# Path Pals — Phase 7 & 7a QA & Release Checklist

## Phase 7a: Developer Account & Store Prep
- [ ] **Google Play Console Account:** Register & complete **Android Developer Verification** (required for Play & smooth Android installs).
- [ ] **Final `applicationId`:** Confirm `applicationId` in `android/app/build.gradle.kts` (`com.pathpals.path_pals` — update to your final unique ID, e.g. `com.yourstudio.pathpals`, *before* first Play upload; cannot change later).
- [ ] **Privacy Policy URL:** Host `docs/privacy_policy.html` on a public HTTPS URL (e.g., GitHub Pages or Netlify) and update the contact email inside it.
- [ ] **Play Store Kids Listing:**
  - Select target age group (Ages 4–9) & complete **Families Policy** + Content Rating questionnaires.
  - **Data Safety form:** *"No data collected, no data shared."*
  - Prepare phone screenshots, feature graphic, and short/long English descriptions.

## Signing & Building (Deferred Until Play Store Launch)
> Release keystore signing is currently skipped; local builds use debug signing. When ready for Play Store release, generate an upload keystore (`keytool`) and configure `release` signing in `android/app/build.gradle.kts`.

1. Build and test flavors locally:
   ```powershell
   # Dev APK for local testing
   flutter build apk --flavor dev --debug

   # Release App Bundle (.aab)
   flutter build appbundle --flavor prod --release
   ```
2. Enable **Play App Signing** in Google Play Console when uploading the production `.aab`.

## Technical Checklist Verification (TRD 4.13)
- [x] Zero permissions in `android/app/src/main/AndroidManifest.xml` (verified by `test/release_compliance_test.dart`).
- [x] Portrait orientation locked (`android:screenOrientation="portrait"` + `SystemChrome.setPreferredOrientations`).
- [x] API 23+ (`minSdk = maxOf(flutter.minSdkVersion, 23)`), latest Play target SDK via Flutter.
- [x] Offline bundled assets: Fredoka `.ttf` fonts + 7 `.wav` audio files + `levels.json` (total assets < 500 KB).
- [x] R8 code/resource shrinking enabled (`isMinifyEnabled = true`, `isShrinkResources = true`).
- [x] AGP 9.1.0 / Gradle 9.3.1 (16 KB memory page size alignment supported).
- [ ] Verify final `.aab` download size is under **30 MB**.

## Install & Manual QA Matrix (TRD 4.11 & 4.13)
- [ ] Fresh install via Play Internal / Closed testing link (< 3 taps, no warnings).
- [ ] Install with Play Protect ON (no warnings or blocks).
- [ ] Test on at least 3 Android devices (e.g., Android 10, 12, 14+, including a 2 GB RAM phone) and confirm 60 fps & < 3 s cold start.
- [ ] Playtest with kids ages 4–9 (Levels 1–15, Level 1 tutorial hand, Level 3 lock bubble, Level 6 fish water intro, Win/Fail feedback, Settings Parental Gate).
- [ ] Update-over-install test (`versionCode` +1): confirm saved stars, unlocked levels, and coins are preserved.
- [ ] Uninstall & reinstall test: confirm clean start without crash.

# Changelog

All notable updates to **BhasaVyas** from initial release to the latest build.

## [3.4.0] — Terms Acceptance Gate, Release Notes Dialog & Automated Release Assets
- **Required Terms & Precautions Checkbox:** Added a mandatory Terms & Precautions agreement checkbox on first-time onboarding and on post-update notices.
- **Post-Update "What's New" Dialog:** Displays a concise list of changes and fixes in the new version alongside Terms & Precautions once after each update.
- **CI Release Asset Fix:** Fixed `release-assets` subfolder paths in `.github/workflows/android-apk.yml` so tagged releases automatically attach all APKs, AAB, `SHA256SUMS.txt`, and update `latest`.

## [3.3.0] — Security Hardening, Backup Export/Import & Speech Cleanup
- **Backup & Data Controls:** Added JSON Backup Export/Import in Settings (restores saved phrases, streaks, and scores; excludes API key) with a 512 KB cap, Slow Playback Default (`0.75x`) toggle, and Delete All Local Data option.
- **App & CI Security:** Added `network_security_config.xml` (HTTPS-only), R8/ProGuard shrinking & obfuscation (`proguard-rules.pro`), `SHA256SUMS.txt` checksum generation, Dependabot config, `SECURITY.md`, and SHA-pinned GitHub Actions.
- **Website Hardening (`bhasavyas.vercel.app`):** Extracted inline JS to `docs/app.js`, tightened CSP (`script-src 'self'`), added `SHA256SUMS.txt` verification link, and added security headers in `docs/vercel.json`.
- **Code Quality & Tests:** Resolved `speech_to_text` deprecations, updated `LICENSE`, and expanded unit tests for backup, slow TTS, and data reset.

## [3.2.0] — Android Lifecycle Hardening, Encrypted Key Storage, Terms & Split Builds
- **Encrypted API Key Storage:** Migrated `gemini_api_key` from plain `SharedPreferences` to `flutter_secure_storage` (Android Keystore / iOS Keychain) with automatic 1-time upgrade migration.
- **Android Native Polish:** Added `AppLifecycleState` audio pause/stop on background/calls, `PopScope` back-button tab navigation, proactive `connectivity_plus` offline banner, and OEM battery optimization helper in Settings.
- **Terms, Privacy & Precautions:** Added `TermsScreen` in-app and Precautions/Terms section on `https://bhasavyas.vercel.app/` covering Google Gemini AI Terms, official downloads, data safety, pronunciation disclaimer, and voice packs.
- **Split-ABI APKs & Play Store AAB:** Updated CI releases to publish `arm64-v8a`, `armeabi-v7a`, universal APK, and `.aab` bundle.
- **License:** Updated to proprietary `Copyright (c) 2026 Dhigveerraju G. All rights reserved.`

## [3.1.0] — Adaptive AI, Spaced Repetition & Purposeful Motion
- **Adaptive Spaced-Repetition Flashcards:** SM-2 light scheduling on `SavedPhrase` with swipeable cards (swipe right for *Got It*, left for *Practice Again*) and "Due Today" prompts on the **Today** tab.
- **Personalized Daily Lessons:** Feeds recent weak pronunciation tips and practiced roleplay scenarios into Daily Lesson generation.
- **Roleplay Reply Hints:** Added a lightbulb **Suggest a Reply** button inside active Roleplay chats with 2 contextual 3-line replies.
- **Purposeful & Accessible Motion:** Added `MotionSpec` (respecting system reduced-motion settings), tactile `ScaleTap` press feedback, animated 7-day progress bar, pulsing lesson skeletons, message entrance animations, and smooth slide/fade transitions.

## [3.0.0] — Warm Modern Studio Redesign, 4-Tab Hub, Flashcards & Reminders
- **Warm Modern Studio Design System:** Deep Navy (`#1E3A5F`) + Warm Saffron (`#E6A82E`) + Warm Paper (`#FAF9F6`) light theme and `#121417` dark theme.
- **4-Tab Navigation:** **Today** (streak, 7-day activity dots, Recommended Next card, progress stats), **Tutor** (Free Chat & Translation), **Practice** (Daily Lesson + Roleplays), and **Phrasebook** (Flashcard Review + Saved + Offline Essentials).
- **2-Step Onboarding with Skip:** Choose language & level, then connect Gemini API key or skip to explore Offline Essentials immediately.
- **Daily Learning Reminders:** Opt-in local notifications (`flutter_local_notifications`) with customizable reminder time in Settings.

## [2.0.0] — Ground-Up Architecture Rewrite & Adaptive Roleplays
- Extracted `LocalStorage` repository ([local_storage.dart](lib/data/local_storage.dart)) from `TutorController` for clean separation of persistence and UI state.
- Adapted all 7 Roleplay scenarios dynamically per selected language (Bengaluru/Kannada, Chennai/Tamil, Kochi/Malayalam, Hyderabad/Telugu, Delhi/Mumbai/Hindi).
- Added **Starter Prompt Chips** in Free Chat for 1-tap translation and conversation starters.
- Added **Language Filter Chips** and **1-Tap Copy** in **Phrasebook → Saved**.
- Updated CI release policy: GitHub Releases are now published only on `v*` version tags or manual workflow dispatch (major updates), while PRs and `main` pushes run checks and build artifacts.

## [1.0.x] — Offline Phrasebook, Completion State & UI Consistency
- Added **Daily Lesson Completed** badge with best daily quiz score in **Daily Lesson**.
- Added **Offline Essentials** survival phrases for all 5 languages in the **Phrasebook** screen.
- Unified `ProficiencyChipBar` across **Free Chat**, **Daily Lesson**, and **Roleplays**.
- Added a collapsible scenario setting hint banner in **Roleplay Chat** and fixed Dark Mode contrast on verified API key status cards.
- Updated custom **BhasaVyas** app icon and native splash screen (`flutter_launcher_icons` & `flutter_native_splash`).
- Added live sound-level equalizer waveform during Tap-to-Speak listening.
- Added per-phrase **Play** button on every 3-line teaching card and 1-tap **Retry** on error bubbles.
- Added Indic `Noto Sans` font fallbacks for Kannada, Devanagari, Tamil, Malayalam, and Telugu.
- Added consistent Proficiency Level controls across **Daily Lesson** and **Roleplays**, roleplay category filter chips, and loading skeletons.
- Added **Preferred Gemini Model** selector (`gemini-3.5-flash-lite` / `gemini-3.8-flash`) and collapsed connected API key view in **Settings**.
- Fixed Android speech capture (`ListenMode.dictation`, 300ms final-result grace window, and automatic fallback to `en-IN` if a device lacks an Indic speech pack) so spoken sentences are captured reliably without false "No speech detected" errors.
- Added a **New Chat / Refresh** button directly in the Free Chat header bar.
- Cleaned up legacy `HoldToSpeak` naming and unused handlers across `SpeechService` and `TutorController`.
- Auto-stop microphone capture after finishing a sentence and expanded Free Chat to support general translation requests across Kannada, Hindi, Tamil, Malayalam, Telugu, and English.
- Removed deprecated `gemini-2.5` fallback models; uses `gemini-3.5-flash-lite` with `gemini-3.8-flash` fallback.
- Automatic semantic build versioning (`v1.0.<build_number>`) in GitHub Releases and in-app **Settings → App Updates**.
- Permanent Android release keystore signing via GitHub Secrets so updates install in place and preserve all user progress.

## [0.5.0] — BhasaVyas Redesign & 5 Languages
- Renamed app to **BhasaVyas** with warm indigo & saffron palette and `Plus Jakarta Sans` typography.
- Added **Tamil (`தமிழ்`)**, **Malayalam (`മലയാളം`)**, and **Telugu (`తెలుగు`)** alongside Kannada (`ಕನ್ನಡ`) and Hindi (`हिन्दी`).
- Replaced Hold-to-Speak with **Tap-to-Speak** inside a compact single-row ChatGPT-style input pill.
- Added **3-line visual phrase cards** (Native Script / Transliteration / Meaning), **Bookmark / Saved Phrases**, **Daily Streak Counter**, **Auto-Scroll**, **Resume** badges on roleplays, and a clean onboarding card.
- Updated Gemini API integration to `gemini-3.5-flash-lite`, removed unsupported parameters, and eliminated model prefilling.

## [0.4.0] — Detailed API Key Verification & Repo Hygiene
- Displayed exact Gemini API error details in **Settings** when verifying keys (`AQ...` / `AIza...`).
- Added `.gitignore`, MIT `LICENSE`, and a full `README.md`.

## [0.3.0] — Auto-Speak, Persistence & GitHub Releases
- Added **Auto-Speak AI Replies** (ChatGPT Voice style).
- Persisted user preferences, Free Chat history, and Roleplay histories locally in `SharedPreferences`.
- Added in-app **Check for Update** in Settings and automated Android APK builds on GitHub Actions.

## [0.1.0] — Initial Release (Bheeshma Tutor)
- Built core Flutter chat tutor for **Kannada** and **Hindi** with **Beginner / Intermediate / Conversational** levels.
- Added **Listen (`1.0x`)** and **`0.75x` Slow** playback, **Pronunciation & Fluency Score (1–10)**, **5-Minute Daily Lessons** with speaking quiz, and **7 Karnataka Roleplay Scenarios**.

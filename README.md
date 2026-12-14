# BhasaVyas — Indian Languages AI Voice & Text Tutor

[![Build Android APK](https://github.com/DhigveerrajuG/BhasaVyas/actions/workflows/android-apk.yml/badge.svg)](https://github.com/DhigveerrajuG/BhasaVyas/actions/workflows/android-apk.yml)
[![Latest Release](https://img.shields.io/github/v/release/DhigveerrajuG/BhasaVyas?label=Android%20APK)](https://github.com/DhigveerrajuG/BhasaVyas/releases/tag/latest)
[![License: All Rights Reserved](https://img.shields.io/badge/License-All%20Rights%20Reserved-navy.svg)](LICENSE)

**BhasaVyas** is a cross-platform Flutter mobile app powered by **Google Gemini** that acts exclusively as an interactive voice and text tutor for spoken **Kannada (`ಕನ್ನಡ`)**, **Hindi (`हिन्दी`)**, **Tamil (`தமிழ்`)**, **Malayalam (`മലയാളം`)**, and **Telugu (`తెలుగు`)**.

---

## Features

- **5-Language Selector & Level Controls**: Quick top-bar language picker for **Kannada (`ಕನ್ನಡ`)**, **Hindi (`हिन्दी`)**, **Tamil (`தமிழ்`)**, **Malayalam (`മലയാളം`)**, and **Telugu (`తెలుగు`)**, plus proficiency selection (**Beginner**, **Intermediate**, **Conversational**).
- **Voice-First ChatGPT-Style Tutor**:
  - **Tap-to-Speak Microphone** supporting native languages and Indian English / Hinglish (`en-IN`).
  - **Auto-Speak AI Replies** plus **Listen (`1.0x`)** and **`0.75x` Slow** playback buttons on every AI message bubble.
  - **Pronunciation & Fluency Feedback**: Voice messages receive a **1–10 score** and a concise tip on specific syllables or words to improve.
- **3-Line Structured Teaching Cards & Bookmarks**: Every taught phrase renders in styled **Native Script**, **English Transliteration**, and **English Meaning** tiers with 1-tap **Bookmark / Saved Phrases**.
- **5-Minute Daily Lessons & Streak Counter**: Generates 5 essential vocabulary words, 2 common phrases, an interactive **Tap to Repeat Aloud** speaking quiz, and tracks your daily practice streak.
- **7 Karnataka-Specific Roleplay Scenarios**:
  1. Auto-rickshaw ride (meter/fare & drop directions)
  2. BMTC bus travel (bus stops & buying a ticket)
  3. Talking to a house help / cook
  4. Talking to a landlord / house owner
  5. Ordering at a Darshini / local hotel
  6. Bargaining at a local market / vegetable shop
  7. Office small talk during a tea break
- **Local Persistence & In-App Update Check**: Saves your Gemini API key, preferences, chat history, and daily lessons locally via `SharedPreferences`, with an in-app **Check for Update** button in Settings.

---

## Download & Install (Android)

1. Visit the official website: **[bhasavyas.vercel.app](https://bhasavyas.vercel.app/)** (or download directly from [GitHub Releases](https://github.com/DhigveerrajuG/BhasaVyas/releases/tag/latest)).
2. Install the APK on your Android device (allow *Install unknown apps* if prompted).
3. Open **Bheeshma Tutor** → tap **Settings** (gear icon) → paste your **Gemini API key** → tap **Save & Verify Key**.
4. Grant **Microphone** permission when prompted to use **Hold to Speak**.

---

## Build From Source

> Requires [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.3+ Dart) and Android Studio / Xcode.

```bash
git clone https://github.com/DhigveerrajuG/BhasaVyas.git
cd BhasaVyas
flutter create . --org com.bheeshma --project-name bheeshma
flutter pub get
flutter test
flutter run
```

---

## Project Structure

```text
lib/
├── data/roleplay_scenarios.dart   # 7 Karnataka everyday roleplay definitions
├── models/tutor_types.dart        # Language, level, message, lesson & feedback models
├── screens/
│   ├── home_screen.dart           # Top bar (ಕನ್ನಡ/हिन्दी, level, auto-speak) & 3-tab nav
│   ├── chat_tab.dart              # Free Chat Tutor tab
│   ├── daily_lesson_tab.dart      # 5-min Daily Lesson & Speaking Quiz tab
│   ├── roleplays_tab.dart         # Roleplay scenario cards
│   ├── roleplay_chat_screen.dart  # In-character roleplay voice/text session
│   └── settings_screen.dart       # Gemini API key, mic permission & update checker
├── services/
│   ├── gemini_service.dart        # Gemini 2.5 Flash REST client & strict tutor prompt
│   └── speech_service.dart        # STT (speech_to_text) & TTS (flutter_tts) wrapper
├── state/tutor_controller.dart    # ChangeNotifier state & SharedPreferences persistence
└── widgets/
    ├── message_bubble.dart        # Chat bubble with 1.0x/0.75x audio & score card
    └── voice_chat_input.dart      # Text input + Hold-to-Speak mic bar
```

---

## License

Copyright (c) 2026 Dhigveerraju G. All rights reserved. See [LICENSE](LICENSE).

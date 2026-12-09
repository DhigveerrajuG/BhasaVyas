# Bheeshmam — Kannada & Hindi AI Voice & Text Tutor

[![Build Android APK](https://github.com/DhigveerrajuG/Bheeshmam/actions/workflows/android-apk.yml/badge.svg)](https://github.com/DhigveerrajuG/Bheeshmam/actions/workflows/android-apk.yml)
[![Latest Release](https://img.shields.io/github/v/release/DhigveerrajuG/Bheeshmam?label=Android%20APK)](https://github.com/DhigveerrajuG/Bheeshmam/releases/tag/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**Bheeshmam** is a cross-platform Flutter mobile app powered by **Google Gemini (`gemini-2.5-flash`)** that acts exclusively as an interactive voice and text tutor for spoken **Kannada (`ಕನ್ನಡ`)** and **Hindi (`हिन्दी`)**.

---

## Features

- **Language & Level Controls**: Instant top-bar toggle between **Kannada (`ಕನ್ನಡ`)** and **Hindi (`हिन्दी`)** plus proficiency selection (**Beginner**, **Intermediate**, **Conversational**).
- **Voice-First ChatGPT-Style Tutor**:
  - **Hold-to-Speak Microphone** supporting Kannada (`kn-IN`), Hindi (`hi-IN`), and Indian English / Kanglish / Hinglish (`en-IN`).
  - **Auto-Speak AI Replies** (toggleable) plus **Listen (`1.0x`)** and **`0.75x` Slow** playback buttons on every AI message bubble.
  - **Pronunciation & Fluency Feedback**: Voice messages receive a **1–10 score** and a concise tip on specific syllables or words to improve.
- **3-Line Structured Teaching Format**: Every taught phrase is presented in **Native Script**, **English Transliteration**, and **English Meaning**, ending with a follow-up prompt in the target language.
- **5-Minute Daily Bite-Sized Lessons**: Generates 5 essential vocabulary words, 2 common phrases, and an interactive **Hold to Repeat Aloud** speaking quiz.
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

1. Download the latest **`app-release.apk`** from [GitHub Releases](https://github.com/DhigveerrajuG/Bheeshmam/releases/tag/latest).
2. Install the APK on your Android device (allow *Install unknown apps* if prompted).
3. Open **Bheeshma Tutor** → tap **Settings** (gear icon) → paste your **Gemini API key** → tap **Save & Verify Key**.
4. Grant **Microphone** permission when prompted to use **Hold to Speak**.

---

## Build From Source

> Requires [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.3+ Dart) and Android Studio / Xcode.

```bash
git clone https://github.com/DhigveerrajuG/Bheeshmam.git
cd Bheeshmam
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

Licensed under the [MIT License](LICENSE).

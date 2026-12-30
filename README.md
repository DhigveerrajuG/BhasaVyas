# BhasaVyas — Indian Languages AI Voice & Text Tutor

[![Build Android APK](https://github.com/DhigveerrajuG/BhasaVyas/actions/workflows/android-apk.yml/badge.svg)](https://github.com/DhigveerrajuG/BhasaVyas/actions/workflows/android-apk.yml)
[![Latest Release](https://img.shields.io/github/v/release/DhigveerrajuG/BhasaVyas?label=Android%20APK)](https://github.com/DhigveerrajuG/BhasaVyas/releases/tag/latest)
[![License: All Rights Reserved](https://img.shields.io/badge/License-All%20Rights%20Reserved-navy.svg)](LICENSE)

**BhasaVyas** is an Android AI voice & text tutor powered by **Google Gemini** for spoken **Kannada (`ಕನ್ನಡ`)**, **Hindi (`हिन्दी`)**, **Tamil (`தமிழ்`)**, **Malayalam (`മലയാളം`)**, and **Telugu (`తెలుగు`)**.

---

## Download & Website

- **Official Website:** **[https://bhasavyas.vercel.app/](https://bhasavyas.vercel.app/)**
- **Direct Releases:** [GitHub Releases](https://github.com/DhigveerrajuG/BhasaVyas/releases)

---

## Core Features

- **4-Tab Learning Hub:** **Today** (streak, 7-day progress, adaptive review prompt), **Tutor** (free chat & translation), **Practice** (daily lessons & city-adapted roleplays), and **Phrasebook** (SM-2 flashcards, saved bookmarks, and offline survival phrases).
- **Voice-First Practice:** Tap-to-Speak with live waveform, `1–10` pronunciation feedback, `1.0x` / `0.75x` slow playback, and 3-line teaching cards.
- **Security & Privacy:** Encrypted Gemini API key storage (`flutter_secure_storage`), `android:allowBackup="false"`, HTTPS-only `network_security_config.xml`, R8/ProGuard shrinking, JSON backup export/import (API key excluded), and no accounts or tracking.

---

## Build From Source

```bash
git clone https://github.com/DhigveerrajuG/BhasaVyas.git
cd BhasaVyas
flutter create . --org com.bhasavyas --project-name bhasavyas --platforms android
flutter pub get
flutter test
flutter run
```

To publish a new versioned release (`APK` + split ABIs + `.aab` + `SHA256SUMS.txt`), push a `v*` tag (`git tag v3.4.0 && git push origin v3.4.0`).

---

## License

Copyright (c) 2026 Dhigveerraju G. All rights reserved. See [LICENSE](LICENSE).

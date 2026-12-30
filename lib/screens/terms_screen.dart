import 'package:flutter/material.dart';

class TermsScreen extends StatelessWidget {
  /// Bump this revision whenever Terms, Privacy, or Warnings change so
  /// existing users see the one-time update notice on their next app launch.
  static const String currentRevision = '2026-12-30-v1';
  static const String appVersion =
      String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

  static const List<String> latestReleaseChanges = [
    'Added JSON Backup Export & Import in Settings (restores phrases, streaks & history; excludes API key).',
    'Added Slow Playback Default (0.75x) toggle and Delete All Local Data option in Settings.',
    'Hardened Android security with HTTPS-only network config and R8 code/resource shrinking.',
    'Updated Terms, Privacy & Precautions with AI accuracy, age requirement, permissions & warranty notices.',
    'Fixed speech recognition deprecations and expanded unit test coverage.',
  ];

  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Terms, Privacy & Precautions')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionCard(
            icon: Icons.gavel_rounded,
            color: colorScheme.primary,
            title: 'Google Gemini AI Terms & Privacy',
            body:
                'BhasaVyas connects directly from your device to Google’s Gemini API using your personal API key. Your typed messages, daily lesson prompts, and speech-to-text transcripts are sent to Google over HTTPS and are governed by Google’s Terms of Service and Gemini API Privacy Policy.\n\n'
                '• Do not share sensitive personal, financial, or government ID details in chats.\n'
                '• Your Gemini API key is encrypted locally on your device and is never sent to any BhasaVyas server.',
          ),
          _SectionCard(
            icon: Icons.verified_user_rounded,
            color: Colors.green.shade700,
            title: 'Download Only from Official Sources',
            body:
                'Only download or update BhasaVyas from https://bhasavyas.vercel.app/ or the official GitHub Releases (DhigveerrajuG/BhasaVyas). Never install APKs from third-party mirror websites.',
          ),
          _SectionCard(
            icon: Icons.key_rounded,
            color: colorScheme.secondary,
            title: 'API Key Security & Billing Caution',
            body:
                'Keep your Gemini API key private and never share screenshots of it. If you enable Pay-As-You-Go billing in Google AI Studio, set a budget alert in Google Cloud. Free-tier keys may occasionally see temporary 503 (high demand) or 429 (rate limit) messages.',
          ),
          _SectionCard(
            icon: Icons.delete_forever_rounded,
            color: colorScheme.error,
            title: 'Uninstalling Deletes Local Progress',
            body:
                'All streaks, saved phrases, chat history, and your API key are stored locally on your device (allowBackup is disabled for security). Uninstalling the app permanently deletes this data. Installing a newer official APK over the existing app preserves your progress.',
          ),
          _SectionCard(
            icon: Icons.record_voice_over_rounded,
            color: colorScheme.primary,
            title: 'Pronunciation Score & Voice Packs',
            body:
                '• The 1–10 Pronunciation & Fluency score evaluates transcribed speech for friendly practice and is not a formal language certification.\n'
                '• Voice playback and recognition require Google Speech Services language data (Kannada, Hindi, Tamil, Malayalam, or Telugu) in Android Settings.',
          ),
          _SectionCard(
            icon: Icons.warning_amber_rounded,
            color: colorScheme.secondary,
            title: 'AI Accuracy Disclaimer',
            body:
                'Gemini AI translations, grammar explanations, and cultural notes are generated automatically and may occasionally contain errors or unnatural phrasing. Do not rely on BhasaVyas for legal, medical, financial, or official translations.',
          ),
          _SectionCard(
            icon: Icons.family_restroom_rounded,
            color: colorScheme.primary,
            title: 'Age Requirement & Supervision',
            body:
                'Connecting a personal Google Gemini API key requires meeting Google AI Studio’s minimum age requirement in your region, or using the app under parent/guardian supervision.',
          ),
          _SectionCard(
            icon: Icons.privacy_tip_rounded,
            color: colorScheme.primary,
            title: 'App Permissions Disclosure',
            body:
                '• Microphone: Used only when you tap to speak for voice practice and pronunciation quizzes.\n'
                '• Notifications: Used solely for optional local daily study reminders. BhasaVyas never sends marketing or tracking push notifications.',
          ),
          _SectionCard(
            icon: Icons.info_outline_rounded,
            color: colorScheme.onSurfaceVariant,
            title: 'No Warranty ("As-Is")',
            body:
                'BhasaVyas is provided "as is" without warranties of any kind. AI responses depend on your internet connection, device speech services, and Google Gemini API availability and quotas.',
          ),
          _SectionCard(
            icon: Icons.copyright_rounded,
            color: colorScheme.onSurfaceVariant,
            title: 'Ownership & License',
            body:
                'Copyright © 2026 Dhigveerraju G. All rights reserved. BhasaVyas, its source code, branding, and official releases belong exclusively to Dhigveerraju G and may be downloaded for personal, non-commercial use only.',
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String body;

  const _SectionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

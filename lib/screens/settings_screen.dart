import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state/tutor_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _keyController;
  bool _obscureKey = true;
  bool _testingKey = false;
  bool _checkingUpdate = false;
  String? _updateStatus;
  String? _latestApkUrl;
  PermissionStatus? _micStatus;

  @override
  void initState() {
    super.initState();
    final controller = context.read<TutorController>();
    _keyController = TextEditingController(text: controller.apiKey);
    _refreshMicStatus();
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _refreshMicStatus() async {
    final status =
        await context.read<TutorController>().speech.checkMicrophonePermission();
    if (mounted) setState(() => _micStatus = status);
  }

  Future<void> _saveAndTestKey() async {
    final controller = context.read<TutorController>();
    final key = _keyController.text.trim();
    await controller.saveApiKey(key);

    if (key.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('API key cleared.')),
        );
      }
      return;
    }

    setState(() => _testingKey = true);
    try {
      final ok = await controller.testApiKey(key);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Gemini API key saved and verified!'
                  : 'Key saved, but Gemini returned an error. Please double-check your key.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Saved key. Could not reach Gemini to verify right now.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _testingKey = false);
    }
  }

  Future<void> _checkForUpdate() async {
    setState(() {
      _checkingUpdate = true;
      _updateStatus = null;
      _latestApkUrl = null;
    });

    try {
      final uri = Uri.parse(
        'https://api.github.com/repos/DhigveerrajuG/Bheeshmam/releases/tags/latest',
      );
      final resp = await http.get(
        uri,
        headers: {'Accept': 'application/vnd.github+json'},
      );
      if (resp.statusCode != 200) {
        setState(() {
          _updateStatus = 'No published APK release found yet on GitHub.';
        });
        return;
      }

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final publishedAt = (data['published_at'] ?? '').toString();
      final assets = (data['assets'] as List<dynamic>? ?? []);
      String? apkUrl;
      for (final asset in assets) {
        final map = asset as Map<String, dynamic>;
        if ((map['name'] ?? '').toString().endsWith('.apk')) {
          apkUrl = map['browser_download_url']?.toString();
          break;
        }
      }

      setState(() {
        _latestApkUrl = apkUrl;
        _updateStatus = apkUrl != null
            ? 'Latest build available (published ${publishedAt.split('T').first}).'
            : 'Release found, but no APK asset attached yet.';
      });
    } catch (_) {
      setState(() {
        _updateStatus = 'Could not reach GitHub to check for updates.';
      });
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _downloadLatestApk() async {
    final url = _latestApkUrl;
    if (url == null) return;
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Gemini API Configuration',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Bheeshma uses gemini-2.5-flash. Your API key is stored locally on this device.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _keyController,
            obscureText: _obscureKey,
            decoration: InputDecoration(
              labelText: 'Gemini API Key',
              hintText: 'AIza...',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscureKey = !_obscureKey),
                icon: Icon(
                  _obscureKey ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _testingKey ? null : _saveAndTestKey,
            icon: _testingKey
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_rounded),
            label: Text(_testingKey ? 'Verifying...' : 'Save & Verify Key'),
          ),
          const Divider(height: 36),
          Text(
            'Voice & Microphone',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.record_voice_over_rounded),
            title: const Text('Auto-Speak AI Replies'),
            subtitle: const Text(
              'Automatically read AI tutor replies aloud like ChatGPT Voice',
            ),
            value: controller.autoSpeak,
            onChanged: (_) => controller.toggleAutoSpeak(),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.mic_rounded),
            title: const Text('Microphone Permission'),
            subtitle: Text(
              _micStatus?.isGranted == true
                  ? 'Granted — ready for Hold-to-Speak'
                  : 'Not granted — tap Allow to enable voice tutoring',
            ),
            trailing: TextButton(
              onPressed: () async {
                final granted =
                    await controller.speech.ensureMicrophonePermission();
                await _refreshMicStatus();
                if (!granted && mounted) {
                  await openAppSettings();
                }
              },
              child: Text(_micStatus?.isGranted == true ? 'Refresh' : 'Allow'),
            ),
          ),
          const Divider(height: 36),
          Text(
            'Conversation',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              controller.clearFreeChat();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Free Chat history cleared.')),
              );
            },
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Clear Free Chat History'),
          ),
          const Divider(height: 36),
          Text(
            'App Updates (GitHub)',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Whenever you push to main on GitHub, a new APK is built automatically.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _checkingUpdate ? null : _checkForUpdate,
            icon: _checkingUpdate
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.system_update_rounded),
            label: Text(_checkingUpdate ? 'Checking...' : 'Check for Update'),
          ),
          if (_updateStatus != null) ...[
            const SizedBox(height: 8),
            Text(_updateStatus!, style: theme.textTheme.bodySmall),
          ],
          if (_latestApkUrl != null) ...[
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _downloadLatestApk,
              icon: const Icon(Icons.download_rounded),
              label: const Text('Download Latest APK'),
            ),
          ],
        ],
      ),
    );
  }
}

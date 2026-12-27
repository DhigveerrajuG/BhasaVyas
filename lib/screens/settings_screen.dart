import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/motion.dart';
import '../state/tutor_controller.dart';
import 'terms_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _appVersion =
      String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

  late final TextEditingController _keyController;
  bool _obscureKey = true;
  bool _testingKey = false;
  bool _editingKey = false;
  String? _keyStatusMessage;
  bool _keyStatusIsError = false;
  bool _checkingUpdate = false;
  String? _updateStatus;
  String? _latestApkUrl;
  PermissionStatus? _micStatus;
  PermissionStatus? _batteryStatus;

  @override
  void initState() {
    super.initState();
    final controller = context.read<TutorController>();
    _keyController = TextEditingController(text: controller.apiKey);
    _editingKey = !controller.hasApiKey;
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
    final battery = await Permission.ignoreBatteryOptimizations.status;
    if (mounted) {
      setState(() {
        _micStatus = status;
        _batteryStatus = battery;
      });
    }
  }

  Future<void> _saveAndTestKey() async {
    final controller = context.read<TutorController>();
    final key = _keyController.text.trim();
    await controller.saveApiKey(key);

    if (key.isEmpty) {
      setState(() {
        _keyStatusMessage = 'API key cleared.';
        _keyStatusIsError = false;
      });
      return;
    }

    setState(() {
      _testingKey = true;
      _keyStatusMessage = null;
    });
    try {
      final errorMessage = await controller.testApiKey(key);
      if (mounted) {
        setState(() {
          if (errorMessage == null) {
            _keyStatusMessage = 'Gemini API key saved and verified!';
            _keyStatusIsError = false;
            _editingKey = false;
          } else {
            _keyStatusMessage = errorMessage;
            _keyStatusIsError = true;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _keyStatusMessage = 'Could not reach Gemini: $e';
          _keyStatusIsError = true;
        });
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
      var uri = Uri.parse(
        'https://api.github.com/repos/DhigveerrajuG/BhasaVyas/releases/latest',
      );
      var resp = await http
          .get(
            uri,
            headers: {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) {
        uri = Uri.parse(
          'https://api.github.com/repos/DhigveerrajuG/BhasaVyas/releases/tags/latest',
        );
        resp = await http
            .get(
              uri,
              headers: {'Accept': 'application/vnd.github+json'},
            )
            .timeout(const Duration(seconds: 10));
      }
      if (resp.statusCode != 200) {
        setState(() {
          _updateStatus = 'No published APK release found yet on GitHub.';
        });
        return;
      }

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final tagName = (data['tag_name'] ?? 'latest').toString();
      final publishedAt = (data['published_at'] ?? '').toString();
      final assets = (data['assets'] as List<dynamic>? ?? []);
      String? apkUrl;
      for (final asset in assets) {
        final map = asset as Map<String, dynamic>;
        final name = (map['name'] ?? '').toString();
        final url = (map['browser_download_url'] ?? '').toString();
        if (name.endsWith('.apk') &&
            url.startsWith('https://github.com/DhigveerrajuG/BhasaVyas/')) {
          apkUrl = url;
          break;
        }
      }

      setState(() {
        _latestApkUrl = apkUrl;
        _updateStatus = apkUrl != null
            ? 'Installed: v$_appVersion • Latest: $tagName (published ${publishedAt.split('T').first}).'
            : 'Release $tagName found, but no APK asset attached yet.';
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
    if (url == null ||
        !url.startsWith('https://github.com/DhigveerrajuG/BhasaVyas/')) {
      return;
    }
    final uri = Uri.parse(url);
    final launched =
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open download link.')),
      );
    }
  }

  Future<void> _showImportBackupDialog(
    BuildContext context,
    TutorController controller,
  ) async {
    final textController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Learning Backup'),
        content: TextField(
          controller: textController,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste the JSON backup exported from BhasaVyas...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    final raw = textController.text.trim();
    textController.dispose();
    if (confirmed != true || raw.isEmpty || !context.mounted) return;
    try {
      final count = await controller.importBackupJson(raw);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup imported! Restored $count new phrases.'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid backup JSON. Please paste an exported backup.'),
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteAllData(
    BuildContext context,
    TutorController controller,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All Local Data?'),
        content: const Text(
          'This will permanently delete your saved phrases, streaks, chat history, daily reminder, and stored Gemini API key from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await controller.deleteAllLocalData();
    _keyController.clear();
    if (context.mounted) {
      setState(() {
        _editingKey = true;
        _keyStatusMessage = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All local data deleted.')),
      );
    }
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
            'Gemini API & Model',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (controller.hasApiKey && !_editingKey)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.check_circle_rounded,
                color: theme.brightness == Brightness.dark
                    ? Colors.green.shade300
                    : Colors.green.shade700,
              ),
              title: const Text('Gemini API Key: Connected'),
              subtitle: const Text('Stored locally on this device'),
              trailing: TextButton(
                onPressed: () => setState(() => _editingKey = true),
                child: const Text('Change'),
              ),
            )
          else ...[
            Text(
              'Paste your Gemini API key (starts with AQ... or AIza...). Stored locally on this device.',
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
                hintText: 'AQ...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscureKey = !_obscureKey),
                  icon: Icon(
                    _obscureKey
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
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
                    label: Text(
                      _testingKey ? 'Verifying...' : 'Save & Verify Key',
                    ),
                  ),
                ),
                if (controller.hasApiKey) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() => _editingKey = false),
                    child: const Text('Cancel'),
                  ),
                ],
              ],
            ),
          ],
          if (_keyStatusMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _keyStatusIsError
                    ? theme.colorScheme.errorContainer
                    : Colors.green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                _keyStatusMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _keyStatusIsError
                      ? theme.colorScheme.onErrorContainer
                      : (theme.brightness == Brightness.dark
                          ? Colors.green.shade300
                          : Colors.green.shade800),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: controller.selectedModel,
            decoration: const InputDecoration(
              labelText: 'Preferred Gemini Model',
              border: OutlineInputBorder(),
            ),
            items: TutorController.availableModels
                .map(
                  (m) => DropdownMenuItem(
                    value: m,
                    child: Text(m),
                  ),
                )
                .toList(),
            onChanged: (model) {
              if (model != null) controller.setSelectedModel(model);
            },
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
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.slow_motion_video_rounded),
            title: const Text('Slow Playback Default (0.75x)'),
            subtitle: const Text(
              'Play auto-spoken replies at a slower learner pace',
            ),
            value: controller.defaultSlowTts,
            onChanged: controller.setDefaultSlowTts,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.mic_rounded),
            title: const Text('Microphone Permission'),
            subtitle: Text(
              _micStatus?.isGranted == true
                  ? 'Granted — ready for Tap-to-Speak'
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
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.notifications_active_outlined),
            title: const Text('Daily Learning Reminder'),
            subtitle: const Text('Gentle 5-minute practice nudge'),
            value: controller.reminderEnabled,
            onChanged: (val) async {
              final messenger = ScaffoldMessenger.of(context);
              final ok = await controller.setReminderEnabled(val);
              if (!ok && mounted) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Notification permission is needed for daily reminders.',
                    ),
                  ),
                );
              }
            },
          ),
          if (controller.reminderEnabled) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_rounded),
              title: const Text('Reminder Time'),
              subtitle: Text(
                TimeOfDay(
                  hour: controller.reminderHour,
                  minute: controller.reminderMinute,
                ).format(context),
              ),
              trailing: TextButton(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: controller.reminderHour,
                      minute: controller.reminderMinute,
                    ),
                  );
                  if (picked != null) {
                    await controller.setReminderTime(
                      picked.hour,
                      picked.minute,
                    );
                  }
                },
                child: const Text('Change'),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.battery_saver_rounded),
              title: const Text('Unrestricted Battery (OEM Fix)'),
              subtitle: Text(
                _batteryStatus?.isGranted == true
                    ? 'Allowed — reminders stay on time'
                    : 'Recommended on Xiaomi/OnePlus/Vivo/Oppo so reminders are not delayed',
              ),
              trailing: TextButton(
                onPressed: () async {
                  await Permission.ignoreBatteryOptimizations.request();
                  await _refreshMicStatus();
                },
                child: Text(
                  _batteryStatus?.isGranted == true ? 'Allowed' : 'Allow',
                ),
              ),
            ),
          ],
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final json = controller.exportBackupJson();
                    await Clipboard.setData(ClipboardData(text: json));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Learning backup copied to clipboard (API key excluded).',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.upload_file_rounded),
                  label: const Text('Export Backup'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showImportBackupDialog(context, controller),
                  icon: const Icon(Icons.download_for_offline_rounded),
                  label: const Text('Import Backup'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(color: theme.colorScheme.error),
            ),
            onPressed: () => _confirmDeleteAllData(context, controller),
            icon: const Icon(Icons.delete_forever_rounded),
            label: const Text('Delete All Local Data'),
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
            'Installed version: v$_appVersion. Whenever you push to main on GitHub, a new versioned APK is built automatically.',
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
          const Divider(height: 36),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.gavel_rounded),
            title: const Text('Terms, Privacy & Precautions'),
            subtitle: const Text(
              'Google Gemini AI terms, data safety & copyright',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              Navigator.of(context).push(
                MotionSpec.slideFadeRoute(const TermsScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}

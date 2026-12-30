import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/motion.dart';
import '../models/tutor_types.dart';
import '../state/tutor_controller.dart';
import 'terms_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  final TextEditingController _keyController = TextEditingController();
  bool _obscure = true;
  bool _verifying = false;
  bool _acceptedTerms = false;
  String? _error;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _finishWithKey(TutorController controller) async {
    final key = _keyController.text.trim();
    if (key.isEmpty) {
      setState(() => _error = 'Paste your Gemini API key or tap Skip below.');
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    await controller.saveApiKey(key);
    try {
      final err = await controller.testApiKey(key);
      if (!mounted) return;
      if (err != null) {
        setState(() {
          _error = err;
          _verifying = false;
        });
        return;
      }
      await controller.completeOnboarding();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Could not verify right now: $e';
          _verifying = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TutorController>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: MotionSpec.duration(context),
          child: _step == 0
              ? _buildLanguageStep(context, controller, theme, colorScheme)
              : _buildApiKeyStep(context, controller, theme, colorScheme),
        ),
      ),
    );
  }

  Widget _buildLanguageStep(
    BuildContext context,
    TutorController controller,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return ListView(
      key: const ValueKey('step_0'),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 12),
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(
              begin: MotionSpec.reduceMotion(context) ? 1.0 : 0.85,
              end: 1.0,
            ),
            duration: MotionSpec.duration(
              context,
              const Duration(milliseconds: 420),
            ),
            curve: Curves.easeOutBack,
            builder: (context, val, child) => Transform.scale(
              scale: val,
              child: Opacity(opacity: val.clamp(0.0, 1.0), child: child),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 72,
                height: 72,
                errorBuilder: (_, __, ___) => CircleAvatar(
                  radius: 36,
                  backgroundColor: colorScheme.primary,
                  child: const Icon(
                    Icons.translate_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Welcome to BhasaVyas',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Choose the language you want to speak and your comfort level.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Text(
          'Target Language',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...TutorLanguage.values.map((lang) {
          final selected = lang == controller.language;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            color: selected
                ? colorScheme.primaryContainer.withValues(alpha: 0.6)
                : null,
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: selected
                    ? colorScheme.primary
                    : colorScheme.surfaceContainerHighest,
                foregroundColor:
                    selected ? colorScheme.onPrimary : colorScheme.onSurface,
                child: Text(lang.nativeLabel.characters.first),
              ),
              title: Text('${lang.displayName} (${lang.nativeLabel})'),
              trailing: selected
                  ? Icon(Icons.check_circle_rounded, color: colorScheme.primary)
                  : null,
              onTap: () => controller.setLanguage(lang),
            ),
          );
        }),
        const SizedBox(height: 16),
        Text(
          'Proficiency Level',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: ProficiencyLevel.values.map((lvl) {
            return ChoiceChip(
              label: Text(lvl.label),
              selected: lvl == controller.level,
              onSelected: (_) => controller.setProficiencyLevel(lvl),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => setState(() => _step = 1),
          child: const Text('Continue'),
        ),
      ],
    );
  }

  Widget _buildApiKeyStep(
    BuildContext context,
    TutorController controller,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return ListView(
      key: const ValueKey('step_1'),
      padding: const EdgeInsets.all(24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            onPressed: () => setState(() => _step = 0),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        const SizedBox(height: 12),
        Icon(Icons.key_rounded, size: 48, color: colorScheme.primary),
        const SizedBox(height: 16),
        Text(
          'Connect Your Gemini API Key',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'BhasaVyas runs privately on your device using your own Gemini key (starts with AQ... or AIza...).',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _keyController,
          obscureText: _obscure,
          decoration: InputDecoration(
            labelText: 'Gemini API Key',
            hintText: 'AQ...',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
              ),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          dense: true,
          value: _acceptedTerms,
          onChanged: _verifying
              ? null
              : (val) => setState(() => _acceptedTerms = val ?? false),
          title: const Text(
            'I agree to the Terms & Conditions, Privacy Policy, and Precautions.',
          ),
        ),
        if (!_acceptedTerms)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Please check the box above to continue.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        const SizedBox(height: 6),
        FilledButton(
          onPressed: (_verifying || !_acceptedTerms)
              ? null
              : () => _finishWithKey(controller),
          child: _verifying
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save & Start Learning'),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: (_verifying || !_acceptedTerms)
              ? null
              : controller.completeOnboarding,
          child: const Text('Skip for now (Explore Offline Phrasebook)'),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MotionSpec.slideFadeRoute(const TermsScreen()),
            );
          },
          icon: const Icon(Icons.gavel_rounded, size: 16),
          label: const Text('Google Gemini Terms, Privacy & Precautions'),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';

class SettingsScreenWeb extends ConsumerStatefulWidget {
  const SettingsScreenWeb({super.key});

  @override
  ConsumerState<SettingsScreenWeb> createState() => _SettingsScreenWebState();
}

class _SettingsScreenWebState extends ConsumerState<SettingsScreenWeb> {
  final _claudeKeyController = TextEditingController();
  final _whisperKeyController = TextEditingController();
  bool _showClaudeKey = false;
  bool _showWhisperKey = false;
  bool _claudeSaved = false;
  bool _whisperSaved = false;

  @override
  void dispose() {
    _claudeKeyController.dispose();
    _whisperKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: Container(
          constraints: BoxConstraints(
              maxWidth: screenWidth > 800 ? 600 : double.infinity),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // API Keys
              Text('API Keys',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.psychology,
                              color: theme.colorScheme.primary, size: 20),
                          const SizedBox(width: 8),
                          const Text('Claude API Key'),
                          const Spacer(),
                          if (_claudeSaved)
                            Icon(Icons.check_circle,
                                color: Colors.green.shade700, size: 18),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _claudeKeyController,
                        obscureText: !_showClaudeKey,
                        decoration: InputDecoration(
                          hintText: 'sk-ant-...',
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(_showClaudeKey
                                    ? Icons.visibility_off
                                    : Icons.visibility),
                                onPressed: () => setState(
                                    () => _showClaudeKey = !_showClaudeKey),
                              ),
                              IconButton(
                                icon: const Icon(Icons.save),
                                onPressed: () {
                                  setState(() => _claudeSaved = true);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content:
                                            Text('Claude API key saved (demo)')),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(Icons.mic,
                              color: theme.colorScheme.primary, size: 20),
                          const SizedBox(width: 8),
                          const Text('Whisper API Key (optional)'),
                          const Spacer(),
                          if (_whisperSaved)
                            Icon(Icons.check_circle,
                                color: Colors.green.shade700, size: 18),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _whisperKeyController,
                        obscureText: !_showWhisperKey,
                        decoration: InputDecoration(
                          hintText: 'sk-...',
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(_showWhisperKey
                                    ? Icons.visibility_off
                                    : Icons.visibility),
                                onPressed: () => setState(
                                    () => _showWhisperKey = !_showWhisperKey),
                              ),
                              IconButton(
                                icon: const Icon(Icons.save),
                                onPressed: () {
                                  setState(() => _whisperSaved = true);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Whisper API key saved (demo)')),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'API keys are stored securely on your device and never sent to our servers.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color:
                      theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                ),
              ),

              const SizedBox(height: 24),

              // Appearance
              Text('Appearance',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    RadioListTile<ThemeMode>(
                      title: const Text('System'),
                      value: ThemeMode.system,
                      groupValue: themeMode,
                      onChanged: (v) =>
                          ref.read(themeModeProvider.notifier).state = v!,
                    ),
                    RadioListTile<ThemeMode>(
                      title: const Text('Light'),
                      value: ThemeMode.light,
                      groupValue: themeMode,
                      onChanged: (v) =>
                          ref.read(themeModeProvider.notifier).state = v!,
                    ),
                    RadioListTile<ThemeMode>(
                      title: const Text('Dark'),
                      value: ThemeMode.dark,
                      groupValue: themeMode,
                      onChanged: (v) =>
                          ref.read(themeModeProvider.notifier).state = v!,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Sync
              Text('Sync',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: Icon(Icons.cloud_done,
                      color: Colors.green.shade700),
                  title: const Text('Online'),
                  subtitle: const Text('Memos are syncing to the cloud'),
                ),
              ),

              const SizedBox(height: 24),

              // Voice
              Text('Voice Input',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.record_voice_over),
                      title: const Text('On-device speech recognition'),
                      subtitle: const Text('Free, works offline'),
                      trailing: Icon(Icons.check_circle,
                          color: Colors.green.shade700, size: 20),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.cloud),
                      title: const Text('Whisper (enhanced accuracy)'),
                      subtitle: Text(_whisperSaved
                          ? 'Configured - used as fallback'
                          : 'Add API key above to enable'),
                      trailing: _whisperSaved
                          ? Icon(Icons.check_circle,
                              color: Colors.green.shade700, size: 20)
                          : Icon(Icons.circle_outlined,
                              color: theme.colorScheme.outlineVariant,
                              size: 20),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              Center(
                child: Text(
                  'MemoMind v1.0.0 (Web Preview)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant
                        .withOpacity(0.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

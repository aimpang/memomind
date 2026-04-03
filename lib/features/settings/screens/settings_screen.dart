import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/theme.dart';
import '../../brainstorm/providers/brainstorm_provider.dart';
import '../../brainstorm/services/claude_service.dart';
import '../../../shared/services/sync_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final isOnline = ref.watch(isOnlineProvider);
    final usage = ref.watch(usageProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Subscription section
          Text('Subscription',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        usage?.isPremium == true
                            ? Icons.workspace_premium
                            : Icons.person_outline,
                        color: usage?.isPremium == true
                            ? Colors.amber.shade700
                            : theme.colorScheme.primary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              usage?.isPremium == true
                                  ? 'Premium Plan'
                                  : 'Free Plan',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              usage?.isPremium == true
                                  ? 'Unlimited brainstorms'
                                  : '${usage?.remaining ?? 5} of ${usage?.limit ?? 5} brainstorms left today',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (usage?.isFree != false) ...[
                    const SizedBox(height: 12),
                    // Usage bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: usage != null
                            ? usage.used / usage.limit
                            : 0,
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                        color: (usage?.remaining ?? 5) <= 1
                            ? theme.colorScheme.error
                            : theme.colorScheme.primary,
                        minHeight: 6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          // TODO: Launch Google Play subscription flow
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Subscription coming soon!')),
                          );
                        },
                        icon: const Icon(Icons.workspace_premium),
                        label: const Text('Upgrade to Premium'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Premium gives you unlimited brainstorms, priority access, and supports MemoMind development.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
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
              leading: Icon(
                isOnline ? Icons.cloud_done : Icons.cloud_off,
                color:
                    isOnline ? Colors.green.shade700 : theme.colorScheme.error,
              ),
              title: Text(isOnline ? 'Online' : 'Offline'),
              subtitle: Text(isOnline
                  ? 'Memos are syncing to the cloud'
                  : 'Changes will sync when you\'re back online'),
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
                  subtitle: const Text('Auto-fallback when on-device fails'),
                  trailing: Icon(Icons.check_circle,
                      color: Colors.green.shade700, size: 20),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
          Center(
            child: Text(
              'MemoMind v1.0.0',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

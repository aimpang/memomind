import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/voice_provider.dart';

class VoiceInputButton extends ConsumerWidget {
  final void Function(String text) onResult;

  const VoiceInputButton({super.key, required this.onResult});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voiceState = ref.watch(voiceNotifierProvider);
    final voiceNotifier = ref.read(voiceNotifierProvider.notifier);
    final theme = Theme.of(context);

    final isActive = voiceState == VoiceState.listening ||
        voiceState == VoiceState.recording;
    final isProcessing = voiceState == VoiceState.processing;

    return GestureDetector(
      onLongPressStart: (_) async {
        await voiceNotifier.startListening(
          onResult: (text, isFinal) {
            if (isFinal && text.isNotEmpty) {
              onResult(text);
            }
          },
          onError: (error) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Voice error: $error'),
                action: voiceNotifier.hasWhisper
                    ? SnackBarAction(
                        label: 'Use Whisper',
                        onPressed: () {},
                      )
                    : null,
              ),
            );
          },
        );
      },
      onLongPressEnd: (_) async {
        final whisperResult = await voiceNotifier.stopListening();
        // If Whisper fallback returned a result, use it
        if (whisperResult != null && whisperResult.isNotEmpty) {
          onResult(whisperResult);
        }
      },
      child: Semantics(
        label: isActive ? 'Recording - release to stop' : 'Hold to record voice memo',
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: isActive ? 72 : 56,
          height: isActive ? 72 : 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive
                ? theme.colorScheme.error
                : theme.colorScheme.primaryContainer,
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: theme.colorScheme.error.withOpacity(0.3),
                      blurRadius: 20,
                      spreadRadius: 4,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: isProcessing
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  )
                : Icon(
                    isActive ? Icons.mic : Icons.mic_none,
                    size: isActive ? 32 : 28,
                    color: isActive
                        ? theme.colorScheme.onError
                        : theme.colorScheme.onPrimaryContainer,
                  ),
          ),
        ),
      ),
    );
  }
}

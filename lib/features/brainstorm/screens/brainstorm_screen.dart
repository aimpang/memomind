import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../memo/providers/memo_provider.dart';
import '../models/brainstorm_thread.dart';
import '../providers/brainstorm_provider.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/structured_card.dart';
import '../../voice/widgets/voice_input_button.dart';

class BrainstormScreen extends ConsumerStatefulWidget {
  final String memoId;

  const BrainstormScreen({super.key, required this.memoId});

  @override
  ConsumerState<BrainstormScreen> createState() => _BrainstormScreenState();
}

class _BrainstormScreenState extends ConsumerState<BrainstormScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  BrainstormThread? _thread;
  ThreadMode _mode = ThreadMode.freeform;

  @override
  void initState() {
    super.initState();
    _initThread();
  }

  Future<void> _initThread() async {
    final notifier = ref.read(brainstormNotifierProvider.notifier);
    final thread = await notifier.getOrCreateThread(widget.memoId, _mode);
    setState(() {
      _thread = thread;
      _mode = thread.mode;
    });
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _thread == null) return;

    final memo = await ref.read(memoByIdProvider(widget.memoId).future);
    if (memo == null) return;

    _inputController.clear();

    final notifier = ref.read(brainstormNotifierProvider.notifier);
    await notifier.sendMessage(
      threadId: _thread!.id,
      userMessage: text.trim(),
      memoContext: '${memo.title}\n\n${memo.body}',
      isStructured: _mode == ThreadMode.structured,
    );

    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final memoAsync = ref.watch(memoByIdProvider(widget.memoId));
    final brainstormState = ref.watch(brainstormNotifierProvider);
    final usage = ref.watch(usageProvider);
    final isLoading = brainstormState.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Brainstorm'),
            if (usage != null && usage.isFree) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: usage.remaining <= 1
                      ? theme.colorScheme.errorContainer
                      : theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${usage.remaining} left',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: usage.remaining <= 1
                        ? theme.colorScheme.onErrorContainer
                        : theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          SegmentedButton<ThreadMode>(
            segments: const [
              ButtonSegment(
                value: ThreadMode.freeform,
                icon: Icon(Icons.chat_bubble_outline, size: 18),
                label: Text('Chat'),
              ),
              ButtonSegment(
                value: ThreadMode.structured,
                icon: Icon(Icons.dashboard_outlined, size: 18),
                label: Text('Cards'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (modes) {
              setState(() => _mode = modes.first);
              if (_thread != null) {
                ref
                    .read(threadServiceProvider)
                    .updateThreadMode(_thread!.id, _mode);
              }
            },
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Memo context banner
          memoAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (memo) {
              if (memo == null) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  border: Border(
                    bottom: BorderSide(
                      color: theme.colorScheme.outlineVariant,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      memo.title.isEmpty ? 'Untitled Memo' : memo.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (memo.body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        memo.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),

          // Messages
          Expanded(
            child: _thread == null
                ? const Center(child: CircularProgressIndicator())
                : _MessageList(
                    threadId: _thread!.id,
                    mode: _mode,
                    scrollController: _scrollController,
                    isLoading: isLoading,
                    onQuickStart: () =>
                        _sendMessage('Help me brainstorm on this idea!'),
                  ),
          ),

          // Error / limit reached display
          if (brainstormState.error != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: brainstormState.isLimitReached
                  ? theme.colorScheme.tertiaryContainer
                  : theme.colorScheme.errorContainer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        brainstormState.isLimitReached
                            ? Icons.stars_rounded
                            : Icons.error_outline,
                        color: brainstormState.isLimitReached
                            ? theme.colorScheme.onTertiaryContainer
                            : theme.colorScheme.onErrorContainer,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          brainstormState.error!,
                          style: TextStyle(
                            color: brainstormState.isLimitReached
                                ? theme.colorScheme.onTertiaryContainer
                                : theme.colorScheme.onErrorContainer,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (brainstormState.isLimitReached) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          // TODO: Navigate to subscription/upgrade screen
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Subscription coming soon!'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.workspace_premium, size: 18),
                        label: const Text('Upgrade to Premium'),
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // Input bar
          SafeArea(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      decoration: InputDecoration(
                        hintText: 'Ask Claude to brainstorm...',
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      onSubmitted: _sendMessage,
                    ),
                  ),
                  const SizedBox(width: 8),
                  VoiceInputButton(
                    onResult: (text) {
                      _inputController.text = text;
                    },
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    onPressed: isLoading
                        ? null
                        : () => _sendMessage(_inputController.text),
                    icon: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    tooltip: 'Send message',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageList extends ConsumerWidget {
  final String threadId;
  final ThreadMode mode;
  final ScrollController scrollController;
  final bool isLoading;
  final VoidCallback onQuickStart;

  const _MessageList({
    required this.threadId,
    required this.mode,
    required this.scrollController,
    required this.isLoading,
    required this.onQuickStart,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messagesAsync = ref.watch(threadMessagesProvider(threadId));
    // Watch reactive streaming text
    final streamingText = ref.watch(streamingTextProvider);

    return messagesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (messages) {
        if (messages.isEmpty && !isLoading) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.psychology_outlined,
                  size: 64,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant
                      .withOpacity(0.4),
                ),
                const SizedBox(height: 12),
                Text(
                  'Start brainstorming!',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Type or speak your thoughts',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant
                            .withOpacity(0.6),
                      ),
                ),
                const SizedBox(height: 20),
                FilledButton.tonalIcon(
                  onPressed: onQuickStart,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Brainstorm this memo'),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          controller: scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: messages.length + (isLoading ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == messages.length) {
              return ChatBubble(
                content: streamingText.isEmpty ? '...' : streamingText,
                isUser: false,
                isStreaming: true,
              );
            }

            final message = messages[index];
            final isUser = message.role == 'user';

            if (!isUser && mode == ThreadMode.structured) {
              return _CopyableCard(content: message.content);
            }

            return _CopyableChat(
              content: message.content,
              isUser: isUser,
            );
          },
        );
      },
    );
  }
}

/// Wraps ChatBubble with long-press to copy
class _CopyableChat extends StatelessWidget {
  final String content;
  final bool isUser;
  const _CopyableChat({required this.content, required this.isUser});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () {
        Clipboard.setData(ClipboardData(text: content));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Copied to clipboard'), duration: Duration(seconds: 1)),
        );
      },
      child: ChatBubble(content: content, isUser: isUser),
    );
  }
}

/// Wraps StructuredCard with long-press to copy
class _CopyableCard extends StatelessWidget {
  final String content;
  const _CopyableCard({required this.content});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () {
        Clipboard.setData(ClipboardData(text: content));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Copied to clipboard'), duration: Duration(seconds: 1)),
        );
      },
      child: StructuredCard(content: content),
    );
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers_web/memo_provider_web.dart';
import '../providers_web/brainstorm_provider_web.dart';
import '../shared/services/mock_thread_service.dart';
import '../features/memo/models/memo_model.dart';
import '../features/brainstorm/models/structured_response.dart';

class BrainstormScreenWeb extends ConsumerStatefulWidget {
  final String memoId;

  const BrainstormScreenWeb({super.key, required this.memoId});

  @override
  ConsumerState<BrainstormScreenWeb> createState() =>
      _BrainstormScreenWebState();
}

class _BrainstormScreenWebState extends ConsumerState<BrainstormScreenWeb> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  ThreadData? _thread;
  String _mode = 'freeform'; // 'freeform' or 'structured'
  List<MessageData> _messages = [];
  bool _isLoading = false;
  String _streamingText = '';
  MemoData? _memo;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final memoService = ref.read(mockMemoServiceProvider);
    final threadService = ref.read(mockThreadServiceProvider);

    _memo = await memoService.getMemoById(widget.memoId);

    var thread = await threadService.getThreadByMemoId(widget.memoId);
    thread ??= await threadService.createThread(
      memoId: widget.memoId,
      userId: 'mock-user',
    );

    setState(() => _thread = thread);
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    if (_thread == null) return;
    final threadService = ref.read(mockThreadServiceProvider);
    final msgs = await threadService.getMessages(_thread!.id);
    setState(() => _messages = msgs);
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _thread == null || _isLoading) return;

    _inputController.clear();
    setState(() => _isLoading = true);

    final threadService = ref.read(mockThreadServiceProvider);
    final claudeService = ref.read(mockClaudeServiceProvider);

    // Save user message
    await threadService.addMessage(
      threadId: _thread!.id,
      role: 'user',
      content: text.trim(),
    );
    await _loadMessages();
    _scrollToBottom();

    // Stream Claude response
    final memoContent = _memo != null ? '${_memo!.title}\n\n${_memo!.body}' : text;
    final stream = _mode == 'structured'
        ? claudeService.streamStructuredResponse(memoContent)
        : claudeService.streamFreeformResponse(memoContent);

    _streamingText = '';
    await for (final chunk in stream) {
      if (!mounted) return;
      setState(() => _streamingText += chunk);
      _scrollToBottom();
    }

    // Save assistant response
    await threadService.addMessage(
      threadId: _thread!.id,
      role: 'assistant',
      content: _streamingText,
    );

    setState(() {
      _streamingText = '';
      _isLoading = false;
    });
    await _loadMessages();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 50), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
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
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Brainstorm'),
        actions: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'freeform',
                icon: Icon(Icons.chat_bubble_outline, size: 18),
                label: Text('Chat'),
              ),
              ButtonSegment(
                value: 'structured',
                icon: Icon(Icons.dashboard_outlined, size: 18),
                label: Text('Cards'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (modes) {
              setState(() => _mode = modes.first);
            },
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: Container(
          constraints: BoxConstraints(
              maxWidth: screenWidth > 800 ? 700 : double.infinity),
          child: Column(
            children: [
              // Memo context banner
              if (_memo != null)
                Container(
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
                        _memo!.title.isEmpty ? 'Untitled Memo' : _memo!.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_memo!.body.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          _memo!.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

              // Messages
              Expanded(
                child: _messages.isEmpty && !_isLoading
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.psychology_outlined,
                              size: 64,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withOpacity(0.4),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Start brainstorming!',
                              style:
                                  theme.textTheme.titleMedium?.copyWith(
                                color:
                                    theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Type a message or tap the button below',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant
                                    .withOpacity(0.6),
                              ),
                            ),
                            const SizedBox(height: 24),
                            FilledButton.tonalIcon(
                              onPressed: () => _sendMessage(
                                  'Help me brainstorm on this idea!'),
                              icon: const Icon(Icons.auto_awesome),
                              label: const Text('Brainstorm this memo'),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length +
                            (_isLoading && _streamingText.isNotEmpty ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == _messages.length) {
                            // Streaming response
                            if (_mode == 'structured') {
                              return _StructuredCardWeb(
                                  content: _streamingText,
                                  isStreaming: true);
                            }
                            return _ChatBubbleWeb(
                              content: _streamingText,
                              isUser: false,
                              isStreaming: true,
                            );
                          }

                          final msg = _messages[index];
                          final isUser = msg.role == 'user';

                          if (!isUser && _mode == 'structured') {
                            return _StructuredCardWeb(content: msg.content);
                          }

                          return _ChatBubbleWeb(
                            content: msg.content,
                            isUser: isUser,
                          );
                        },
                      ),
              ),

              // Input bar
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: SafeArea(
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
                      // Mic placeholder
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.primaryContainer,
                        ),
                        child: Icon(
                          Icons.mic_none,
                          size: 22,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton.filled(
                        onPressed: _isLoading
                            ? null
                            : () => _sendMessage(_inputController.text),
                        icon: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2),
                              )
                            : const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- Chat Bubble ----

class _ChatBubbleWeb extends StatelessWidget {
  final String content;
  final bool isUser;
  final bool isStreaming;

  const _ChatBubbleWeb({
    required this.content,
    required this.isUser,
    this.isStreaming = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.psychology,
                        size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      'Claude',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (isStreaming) ...[
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            SelectableText(
              content,
              style: TextStyle(
                color: isUser
                    ? theme.colorScheme.onPrimaryContainer
                    : theme.colorScheme.onSurface,
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Structured Card ----

class _StructuredCardWeb extends StatelessWidget {
  final String content;
  final bool isStreaming;

  const _StructuredCardWeb({
    required this.content,
    this.isStreaming = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final response = StructuredResponse.tryParse(content);

    if (response == null) {
      // Still streaming or not valid JSON - show as plain text
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                if (isStreaming)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                Expanded(
                  child: Text(
                    isStreaming ? 'Generating structured brainstorm...' : content,
                    style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ideas
          if (response.ideas.isNotEmpty) ...[
            _SectionHeader(icon: Icons.lightbulb_outline, title: 'Ideas'),
            ...response.ideas.map((idea) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(idea.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600)),
                            ),
                            if (idea.category != null)
                              Chip(
                                label: Text(idea.category!,
                                    style: const TextStyle(fontSize: 11)),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(idea.description,
                            style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                )),
            const SizedBox(height: 12),
          ],

          // Pros & Cons
          if (response.prosCons.isNotEmpty) ...[
            _SectionHeader(
                icon: Icons.balance_outlined, title: 'Pros & Cons'),
            ...response.prosCons.map((pc) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pc.topic,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Icon(Icons.thumb_up_outlined,
                                        size: 16,
                                        color: Colors.green.shade700),
                                    const SizedBox(width: 4),
                                    Text('Pros',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.green.shade700,
                                            fontSize: 13)),
                                  ]),
                                  const SizedBox(height: 4),
                                  ...pc.pros.map((p) => Padding(
                                        padding: const EdgeInsets.only(
                                            bottom: 2),
                                        child: Text('+ $p',
                                            style: const TextStyle(
                                                fontSize: 13)),
                                      )),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Icon(Icons.thumb_down_outlined,
                                        size: 16,
                                        color: Colors.red.shade700),
                                    const SizedBox(width: 4),
                                    Text('Cons',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.red.shade700,
                                            fontSize: 13)),
                                  ]),
                                  const SizedBox(height: 4),
                                  ...pc.cons.map((c) => Padding(
                                        padding: const EdgeInsets.only(
                                            bottom: 2),
                                        child: Text('- $c',
                                            style: const TextStyle(
                                                fontSize: 13)),
                                      )),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
            const SizedBox(height: 12),
          ],

          // Action Items
          if (response.actionItems.isNotEmpty) ...[
            _SectionHeader(icon: Icons.checklist, title: 'Action Items'),
            Card(
              child: Column(
                children: response.actionItems
                    .map((item) => _ActionItemTile(item: item))
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Questions
          if (response.questions.isNotEmpty) ...[
            _SectionHeader(
                icon: Icons.help_outline, title: 'Questions to Explore'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: response.questions
                      .map((q) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.arrow_right,
                                    size: 20,
                                    color: theme.colorScheme.primary),
                                const SizedBox(width: 8),
                                Expanded(child: Text(q)),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text(title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              )),
        ],
      ),
    );
  }
}

class _ActionItemTile extends StatefulWidget {
  final ActionItem item;
  const _ActionItemTile({required this.item});

  @override
  State<_ActionItemTile> createState() => _ActionItemTileState();
}

class _ActionItemTileState extends State<_ActionItemTile> {
  late bool _checked;

  @override
  void initState() {
    super.initState();
    _checked = widget.item.isCompleted;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final priorityColor = switch (widget.item.priority) {
      'high' => Colors.red.shade700,
      'medium' => Colors.orange.shade700,
      'low' => Colors.green.shade700,
      _ => theme.colorScheme.onSurfaceVariant,
    };

    return CheckboxListTile(
      value: _checked,
      onChanged: (v) => setState(() => _checked = v ?? false),
      title: Text(
        widget.item.task,
        style: TextStyle(
          fontSize: 14,
          decoration: _checked ? TextDecoration.lineThrough : null,
          color: _checked ? theme.colorScheme.onSurfaceVariant : null,
        ),
      ),
      secondary: widget.item.priority != null
          ? Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: priorityColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.item.priority!.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: priorityColor,
                ),
              ),
            )
          : null,
      controlAffinity: ListTileControlAffinity.leading,
      dense: true,
    );
  }
}

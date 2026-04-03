import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers_web/memo_provider_web.dart';
import '../features/memo/models/memo_model.dart';

class MemoEditorScreenWeb extends ConsumerStatefulWidget {
  final String? memoId;

  const MemoEditorScreenWeb({super.key, this.memoId});

  @override
  ConsumerState<MemoEditorScreenWeb> createState() =>
      _MemoEditorScreenWebState();
}

class _MemoEditorScreenWebState extends ConsumerState<MemoEditorScreenWeb> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  Timer? _autoSaveTimer;
  MemoData? _memo;
  bool _isNew = true;
  MemoMode _mode = MemoMode.freeform;

  @override
  void initState() {
    super.initState();
    _loadMemo();
  }

  Future<void> _loadMemo() async {
    if (widget.memoId != null) {
      final service = ref.read(mockMemoServiceProvider);
      final memo = await service.getMemoById(widget.memoId!);
      if (memo != null && mounted) {
        setState(() {
          _memo = memo;
          _isNew = false;
          _mode = memo.mode;
          _titleController.text = memo.title;
          _bodyController.text = memo.body;
        });
      }
    }
  }

  void _startAutoSave() {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(seconds: 2), _save);
  }

  Future<void> _save() async {
    final service = ref.read(mockMemoServiceProvider);

    if (_isNew) {
      _memo = await service.createMemo(
        userId: 'mock-user',
        title: _titleController.text,
        body: _bodyController.text,
        mode: _mode,
      );
      _isNew = false;
    } else if (_memo != null) {
      _memo!.title = _titleController.text;
      _memo!.body = _bodyController.text;
      _memo!.mode = _mode;
      await service.updateMemo(_memo!);
    }
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'New Memo' : 'Edit Memo'),
        actions: [
          SegmentedButton<MemoMode>(
            segments: const [
              ButtonSegment(
                value: MemoMode.freeform,
                icon: Icon(Icons.chat_bubble_outline, size: 18),
                label: Text('Free'),
              ),
              ButtonSegment(
                value: MemoMode.structured,
                icon: Icon(Icons.dashboard_outlined, size: 18),
                label: Text('Cards'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (modes) {
              setState(() => _mode = modes.first);
              _startAutoSave();
            },
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 8),
          if (_memo != null)
            IconButton(
              icon: const Icon(Icons.psychology),
              tooltip: 'Brainstorm with Claude',
              onPressed: () async {
                await _save();
                if (context.mounted) {
                  context.go('/brainstorm/${_memo!.id}');
                }
              },
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: Container(
          constraints:
              BoxConstraints(maxWidth: screenWidth > 800 ? 700 : double.infinity),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _titleController,
                style: theme.textTheme.headlineSmall,
                decoration: const InputDecoration(
                  hintText: 'Title',
                  border: InputBorder.none,
                ),
                onChanged: (_) => _startAutoSave(),
              ),
              const Divider(),
              Expanded(
                child: TextField(
                  controller: _bodyController,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: theme.textTheme.bodyLarge,
                  decoration: const InputDecoration(
                    hintText:
                        'Start writing your idea...\n\n(On mobile, you\'d hold the mic button to speak)',
                    border: InputBorder.none,
                  ),
                  onChanged: (_) => _startAutoSave(),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    await _save();
                    if (context.mounted) context.go('/');
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Save'),
                ),
              ),
              const SizedBox(width: 16),
              // Mic button placeholder for web
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primaryContainer,
                ),
                child: Icon(
                  Icons.mic_none,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

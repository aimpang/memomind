import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/providers/auth_provider.dart';
import '../models/memo.dart';
import '../providers/memo_provider.dart';
import '../../voice/widgets/voice_input_button.dart';

class MemoEditorScreen extends ConsumerStatefulWidget {
  final String? memoId;

  const MemoEditorScreen({super.key, this.memoId});

  @override
  ConsumerState<MemoEditorScreen> createState() => _MemoEditorScreenState();
}

class _MemoEditorScreenState extends ConsumerState<MemoEditorScreen> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _tagController = TextEditingController();
  Timer? _autoSaveTimer;
  Memo? _memo;
  bool _isNew = true;
  MemoMode _mode = MemoMode.freeform;
  List<String> _tags = [];
  bool _isSaving = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _loadMemo();
  }

  Future<void> _loadMemo() async {
    if (widget.memoId != null) {
      final memoService = ref.read(memoServiceProvider);
      final memo = await memoService.getMemoById(widget.memoId!);
      if (memo != null && mounted) {
        setState(() {
          _memo = memo;
          _isNew = false;
          _mode = memo.mode;
          _tags = List.from(memo.tags);
          _titleController.text = memo.title;
          _bodyController.text = memo.body;
        });
      }
    }
  }

  void _startAutoSave() {
    setState(() => _saved = false);
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(seconds: 2), () async {
      await _save();
      if (mounted) setState(() => _saved = true);
      // Hide the saved indicator after 2 seconds
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _saved = false);
      });
    });
  }

  Future<void> _save() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _isSaving = true);
    final memoService = ref.read(memoServiceProvider);

    if (_isNew) {
      _memo = await memoService.createMemo(
        userId: user.uid,
        title: _titleController.text,
        body: _bodyController.text,
        mode: _mode,
        tags: _tags,
      );
      _isNew = false;
    } else if (_memo != null) {
      _memo!.title = _titleController.text;
      _memo!.body = _bodyController.text;
      _memo!.mode = _mode;
      _memo!.tags = _tags;
      await memoService.updateMemo(_memo!);
    }

    if (mounted) setState(() => _isSaving = false);
  }

  void _addTag(String tag) {
    final trimmed = tag.trim().toLowerCase();
    if (trimmed.isNotEmpty && !_tags.contains(trimmed)) {
      setState(() => _tags.add(trimmed));
      _tagController.clear();
      _startAutoSave();
    }
  }

  void _removeTag(String tag) {
    setState(() => _tags.remove(tag));
    _startAutoSave();
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    _titleController.dispose();
    _bodyController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  void _onVoiceResult(String text) {
    final currentBody = _bodyController.text;
    _bodyController.text =
        currentBody.isEmpty ? text : '$currentBody\n$text';
    _bodyController.selection = TextSelection.fromPosition(
      TextPosition(offset: _bodyController.text.length),
    );
    _startAutoSave();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(_isNew ? 'New Memo' : 'Edit Memo'),
            if (_isSaving) ...[
              const SizedBox(width: 8),
              SizedBox(
                width: 14, height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2, color: theme.colorScheme.primary,
                ),
              ),
            ] else if (_saved) ...[
              const SizedBox(width: 8),
              Icon(Icons.cloud_done_outlined, size: 18, color: theme.colorScheme.primary),
            ],
          ],
        ),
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
        ],
      ),
      body: Padding(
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
            // Tags row
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                ..._tags.map((tag) => Chip(
                      label: Text(tag, style: const TextStyle(fontSize: 12)),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      onDeleted: () => _removeTag(tag),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    )),
                SizedBox(
                  width: 120,
                  height: 36,
                  child: TextField(
                    controller: _tagController,
                    style: const TextStyle(fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: '+ Add tag',
                      hintStyle: TextStyle(fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                    ),
                    onSubmitted: _addTag,
                  ),
                ),
              ],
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
                  hintText: 'Start writing or tap the mic to speak...',
                  border: InputBorder.none,
                ),
                onChanged: (_) => _startAutoSave(),
              ),
            ),
          ],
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
                    if (context.mounted) context.pop();
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Save'),
                ),
              ),
              const SizedBox(width: 16),
              VoiceInputButton(onResult: _onVoiceResult),
            ],
          ),
        ),
      ),
    );
  }
}

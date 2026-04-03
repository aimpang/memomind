import 'dart:async';
import 'package:uuid/uuid.dart';

import '../../features/memo/models/memo_model.dart';

class MockMemoService {
  static const _uuid = Uuid();
  final List<MemoData> _memos = [];
  final _controller = StreamController<List<MemoData>>.broadcast();

  MockMemoService() {
    // Add sample memos
    final now = DateTime.now();
    _memos.addAll([
      MemoData(
        id: _uuid.v4(),
        userId: 'mock-user',
        title: 'App idea: habit tracker with AI coaching',
        body:
            'What if there was a habit tracker that uses AI to understand WHY you break habits and gives personalized coaching? Not just reminders, but actual behavioral insights.',
        tags: ['app-idea', 'AI'],
        mode: MemoMode.freeform,
        createdAt: now.subtract(const Duration(hours: 2)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        syncStatus: SyncStatusEnum.synced,
      ),
      MemoData(
        id: _uuid.v4(),
        userId: 'mock-user',
        title: 'Podcast episode topics',
        body:
            'Need to brainstorm topics for next month\'s episodes. Something around developer productivity and AI tools. Maybe interview format?',
        tags: ['podcast', 'content'],
        mode: MemoMode.structured,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
        syncStatus: SyncStatusEnum.synced,
      ),
      MemoData(
        id: _uuid.v4(),
        userId: 'mock-user',
        title: 'Weekend project: smart garden monitor',
        body:
            'ESP32 + soil moisture sensors + camera. Could use Claude to analyze plant health from photos. Solar powered?',
        tags: ['hardware', 'garden'],
        mode: MemoMode.freeform,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 3)),
        syncStatus: SyncStatusEnum.pending,
      ),
    ]);
    _notify();
  }

  void _notify() {
    _controller.add(List.unmodifiable(_memos));
  }

  Stream<List<MemoData>> watchMemos(String userId) {
    return _controller.stream;
  }

  List<MemoData> getMemosSync() => List.unmodifiable(_memos);

  Future<List<MemoData>> getMemos(String userId) async {
    return List.unmodifiable(_memos);
  }

  Future<MemoData?> getMemoById(String id) async {
    try {
      return _memos.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<MemoData> createMemo({
    required String userId,
    String title = '',
    String body = '',
    MemoMode mode = MemoMode.freeform,
    List<String> tags = const [],
  }) async {
    final now = DateTime.now();
    final memo = MemoData(
      id: _uuid.v4(),
      userId: userId,
      title: title,
      body: body,
      tags: tags,
      mode: mode,
      createdAt: now,
      updatedAt: now,
      syncStatus: SyncStatusEnum.pending,
    );
    _memos.insert(0, memo);
    _notify();
    return memo;
  }

  Future<void> updateMemo(MemoData memo) async {
    final index = _memos.indexWhere((m) => m.id == memo.id);
    if (index != -1) {
      _memos[index] = memo.copyWith(
        updatedAt: DateTime.now(),
        syncStatus: SyncStatusEnum.pending,
      );
      _notify();
    }
  }

  Future<void> deleteMemo(String id) async {
    _memos.removeWhere((m) => m.id == id);
    _notify();
  }

  Future<List<MemoData>> searchMemos(String userId, String query) async {
    final lowerQuery = query.toLowerCase();
    return _memos.where((memo) {
      return memo.title.toLowerCase().contains(lowerQuery) ||
          memo.body.toLowerCase().contains(lowerQuery) ||
          memo.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
    }).toList();
  }

  void dispose() {
    _controller.close();
  }
}

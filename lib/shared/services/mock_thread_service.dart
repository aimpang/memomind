import 'dart:async';
import 'package:uuid/uuid.dart';

class ThreadData {
  final String id;
  final String memoId;
  final String userId;
  String mode; // 'freeform' or 'structured'
  final DateTime createdAt;
  DateTime updatedAt;

  ThreadData({
    required this.id,
    required this.memoId,
    required this.userId,
    required this.mode,
    required this.createdAt,
    required this.updatedAt,
  });
}

class MessageData {
  final String threadId;
  final String role;
  final String content;
  final DateTime timestamp;

  MessageData({
    required this.threadId,
    required this.role,
    required this.content,
    required this.timestamp,
  });
}

class MockThreadService {
  static const _uuid = Uuid();
  final List<ThreadData> _threads = [];
  final List<MessageData> _messages = [];
  final Map<String, StreamController<List<MessageData>>> _messageControllers =
      {};

  Future<ThreadData?> getThreadByMemoId(String memoId) async {
    try {
      return _threads.firstWhere((t) => t.memoId == memoId);
    } catch (_) {
      return null;
    }
  }

  Future<ThreadData> createThread({
    required String memoId,
    required String userId,
    String mode = 'freeform',
  }) async {
    final now = DateTime.now();
    final thread = ThreadData(
      id: _uuid.v4(),
      memoId: memoId,
      userId: userId,
      mode: mode,
      createdAt: now,
      updatedAt: now,
    );
    _threads.add(thread);
    return thread;
  }

  Future<List<MessageData>> getMessages(String threadId) async {
    return _messages.where((m) => m.threadId == threadId).toList();
  }

  Future<void> addMessage({
    required String threadId,
    required String role,
    required String content,
  }) async {
    final message = MessageData(
      threadId: threadId,
      role: role,
      content: content,
      timestamp: DateTime.now(),
    );
    _messages.add(message);
    _notifyMessages(threadId);
  }

  Stream<List<MessageData>> watchMessages(String threadId) {
    _messageControllers[threadId] ??=
        StreamController<List<MessageData>>.broadcast();

    // Emit current messages immediately
    Future.microtask(() => _notifyMessages(threadId));

    return _messageControllers[threadId]!.stream;
  }

  void _notifyMessages(String threadId) {
    final controller = _messageControllers[threadId];
    if (controller != null && !controller.isClosed) {
      final msgs = _messages.where((m) => m.threadId == threadId).toList();
      controller.add(msgs);
    }
  }

  Future<void> updateThreadMode(String threadId, String mode) async {
    final thread = _threads.where((t) => t.id == threadId).firstOrNull;
    if (thread != null) {
      thread.mode = mode;
    }
  }

  void dispose() {
    for (final c in _messageControllers.values) {
      c.close();
    }
  }
}

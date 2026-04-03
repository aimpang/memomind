import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';

import '../models/brainstorm_thread.dart';

class ThreadService {
  final Isar _isar;
  static const _uuid = Uuid();

  ThreadService(this._isar);

  Future<BrainstormThread?> getThreadByMemoId(String memoId) async {
    return _isar.brainstormThreads
        .filter()
        .memoIdEqualTo(memoId)
        .findFirst();
  }

  Future<BrainstormThread> createThread({
    required String memoId,
    required String userId,
    String? id,
    ThreadMode mode = ThreadMode.freeform,
  }) async {
    final now = DateTime.now();
    final thread = BrainstormThread()
      ..id = id ?? _uuid.v4()
      ..memoId = memoId
      ..userId = userId
      ..mode = mode
      ..createdAt = now
      ..updatedAt = now
      ..syncStatus = id != null ? ThreadSyncStatus.synced : ThreadSyncStatus.pending;

    await _isar.writeTxn(() async {
      await _isar.brainstormThreads.put(thread);
    });

    return thread;
  }

  Future<List<Message>> getMessages(String threadId) async {
    return _isar.messages
        .filter()
        .threadIdEqualTo(threadId)
        .sortByTimestamp()
        .findAll();
  }

  Future<void> addMessage({
    required String threadId,
    required String role,
    required String content,
  }) async {
    final message = Message()
      ..threadId = threadId
      ..role = role
      ..content = content
      ..timestamp = DateTime.now();

    await _isar.writeTxn(() async {
      await _isar.messages.put(message);
    });

    // Update thread timestamp
    final thread = await _isar.brainstormThreads
        .filter()
        .idEqualTo(threadId)
        .findFirst();
    if (thread != null) {
      thread.updatedAt = DateTime.now();
      thread.syncStatus = ThreadSyncStatus.pending;
      await _isar.writeTxn(() async {
        await _isar.brainstormThreads.put(thread);
      });
    }
  }

  Future<void> updateThreadMode(String threadId, ThreadMode mode) async {
    final thread = await _isar.brainstormThreads
        .filter()
        .idEqualTo(threadId)
        .findFirst();
    if (thread != null) {
      thread.mode = mode;
      thread.updatedAt = DateTime.now();
      await _isar.writeTxn(() async {
        await _isar.brainstormThreads.put(thread);
      });
    }
  }

  Future<List<BrainstormThread>> getPendingThreads() async {
    return _isar.brainstormThreads
        .filter()
        .syncStatusEqualTo(ThreadSyncStatus.pending)
        .findAll();
  }

  Future<void> markSynced(String threadId) async {
    final thread = await _isar.brainstormThreads
        .filter()
        .idEqualTo(threadId)
        .findFirst();
    if (thread != null) {
      thread.syncStatus = ThreadSyncStatus.synced;
      await _isar.writeTxn(() async {
        await _isar.brainstormThreads.put(thread);
      });
    }
  }

  Stream<List<Message>> watchMessages(String threadId) {
    return _isar.messages
        .filter()
        .threadIdEqualTo(threadId)
        .sortByTimestamp()
        .watch(fireImmediately: true);
  }
}

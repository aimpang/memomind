import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';

import '../models/memo.dart';

class MemoService {
  final Isar _isar;
  static const _uuid = Uuid();

  MemoService(this._isar);

  Stream<List<Memo>> watchMemos(String userId) {
    return _isar.memos
        .filter()
        .userIdEqualTo(userId)
        .sortByUpdatedAtDesc()
        .watch(fireImmediately: true);
  }

  Future<List<Memo>> getMemos(String userId) async {
    return _isar.memos
        .filter()
        .userIdEqualTo(userId)
        .sortByUpdatedAtDesc()
        .findAll();
  }

  Future<Memo?> getMemoById(String id) async {
    return _isar.memos.filter().idEqualTo(id).findFirst();
  }

  Future<Memo> createMemo({
    required String userId,
    String? id,
    String title = '',
    String body = '',
    MemoMode mode = MemoMode.freeform,
    List<String> tags = const [],
  }) async {
    final now = DateTime.now();
    final memo = Memo()
      ..id = id ?? _uuid.v4()
      ..userId = userId
      ..title = title
      ..body = body
      ..tags = tags
      ..mode = mode
      ..createdAt = now
      ..updatedAt = now
      ..syncStatus = id != null ? SyncStatus.synced : SyncStatus.pending;

    await _isar.writeTxn(() async {
      await _isar.memos.put(memo);
    });

    return memo;
  }

  Future<void> updateMemo(Memo memo) async {
    memo.updatedAt = DateTime.now();
    memo.syncStatus = SyncStatus.pending;

    await _isar.writeTxn(() async {
      await _isar.memos.put(memo);
    });
  }

  /// Update without changing timestamp or sync status (used by sync)
  Future<void> updateMemoNoTimestamp(Memo memo) async {
    await _isar.writeTxn(() async {
      await _isar.memos.put(memo);
    });
  }

  Future<void> deleteMemo(String id) async {
    await _isar.writeTxn(() async {
      await _isar.memos.filter().idEqualTo(id).deleteAll();
    });
  }

  Future<List<Memo>> searchMemos(String userId, String query) async {
    final lowerQuery = query.toLowerCase();
    final allMemos = await getMemos(userId);
    return allMemos.where((memo) {
      return memo.title.toLowerCase().contains(lowerQuery) ||
          memo.body.toLowerCase().contains(lowerQuery) ||
          memo.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
    }).toList();
  }

  Future<List<Memo>> getPendingMemos() async {
    return _isar.memos
        .filter()
        .syncStatusEqualTo(SyncStatus.pending)
        .findAll();
  }

  Future<void> markSynced(String id) async {
    final memo = await getMemoById(id);
    if (memo != null) {
      memo.syncStatus = SyncStatus.synced;
      await _isar.writeTxn(() async {
        await _isar.memos.put(memo);
      });
    }
  }
}

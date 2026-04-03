import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/memo/models/memo.dart';
import '../../features/memo/services/memo_service.dart';
import '../../features/memo/providers/memo_provider.dart';
import '../../features/brainstorm/models/brainstorm_thread.dart';
import '../../features/brainstorm/services/thread_service.dart';
import '../../features/brainstorm/providers/brainstorm_provider.dart';
import '../../features/auth/providers/auth_provider.dart';

class SyncService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MemoService _memoService;
  final ThreadService _threadService;
  final String _userId;

  StreamSubscription? _connectivitySub;
  Timer? _periodicSync;

  // Track sync state for UI
  final _syncStateController = StreamController<SyncState>.broadcast();
  Stream<SyncState> get syncState => _syncStateController.stream;
  SyncState _lastState = SyncState.idle;

  SyncService({
    required MemoService memoService,
    required ThreadService threadService,
    required String userId,
  })  : _memoService = memoService,
        _threadService = threadService,
        _userId = userId;

  void startSync() {
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final hasConnection = results.any((r) => r != ConnectivityResult.none);
      if (hasConnection) syncAll();
    });

    _periodicSync = Timer.periodic(
      const Duration(minutes: 5),
      (_) => syncAll(),
    );

    syncAll();
  }

  void stopSync() {
    _connectivitySub?.cancel();
    _periodicSync?.cancel();
    _syncStateController.close();
  }

  Future<void> syncAll() async {
    _emitState(SyncState.syncing);
    try {
      await Future.wait([
        _syncMemos(),
        _syncThreads(),
      ]);
      _emitState(SyncState.idle);
    } catch (e) {
      _emitState(SyncState.error, error: e.toString());
    }
  }

  void _emitState(SyncState state, {String? error}) {
    _lastState = state;
    if (!_syncStateController.isClosed) {
      _syncStateController.add(state);
    }
  }

  CollectionReference<Map<String, dynamic>> _userCollection(String sub) {
    return _firestore.collection('users').doc(_userId).collection(sub);
  }

  // ---- MEMO SYNC ----

  Future<void> _syncMemos() async {
    // Upload pending local memos
    final pendingMemos = await _memoService.getPendingMemos();
    for (final memo in pendingMemos) {
      try {
        await _userCollection('memos')
            .doc(memo.id)
            .set(memo.toFirestore(), SetOptions(merge: true));
        await _memoService.markSynced(memo.id);
      } catch (e) {
        // Individual memo sync failure - continue with others
      }
    }

    // Download remote memos
    final remoteSnapshot = await _userCollection('memos').get();

    for (final doc in remoteSnapshot.docs) {
      final remoteMemo = Memo.fromFirestore(doc.data());
      final localMemo = await _memoService.getMemoById(remoteMemo.id);

      if (localMemo == null) {
        // New remote memo - save with the SAME id
        await _memoService.createMemo(
          id: remoteMemo.id,
          userId: remoteMemo.userId,
          title: remoteMemo.title,
          body: remoteMemo.body,
          mode: remoteMemo.mode,
          tags: remoteMemo.tags,
        );
      } else if (localMemo.syncStatus == SyncStatus.pending &&
          remoteMemo.updatedAt.isAfter(localMemo.updatedAt)) {
        // Both modified - mark conflict
        localMemo.syncStatus = SyncStatus.conflict;
        await _memoService.updateMemoNoTimestamp(localMemo);
      } else if (remoteMemo.updatedAt.isAfter(localMemo.updatedAt) &&
          localMemo.syncStatus == SyncStatus.synced) {
        // Remote is newer, local untouched - update local
        localMemo.title = remoteMemo.title;
        localMemo.body = remoteMemo.body;
        localMemo.tags = remoteMemo.tags;
        localMemo.mode = remoteMemo.mode;
        localMemo.updatedAt = remoteMemo.updatedAt;
        localMemo.syncStatus = SyncStatus.synced;
        await _memoService.updateMemoNoTimestamp(localMemo);
      }
    }
  }

  // ---- THREAD & MESSAGE SYNC ----

  Future<void> _syncThreads() async {
    // Upload pending threads
    final pendingThreads = await _threadService.getPendingThreads();
    for (final thread in pendingThreads) {
      try {
        await _userCollection('threads')
            .doc(thread.id)
            .set(thread.toFirestore(), SetOptions(merge: true));

        // Upload all messages for this thread
        final messages = await _threadService.getMessages(thread.id);
        final batch = _firestore.batch();
        for (final msg in messages) {
          final msgRef = _userCollection('threads')
              .doc(thread.id)
              .collection('messages')
              .doc('${msg.timestamp.millisecondsSinceEpoch}_${msg.role}');
          batch.set(msgRef, msg.toFirestore(), SetOptions(merge: true));
        }
        await batch.commit();

        await _threadService.markSynced(thread.id);
      } catch (e) {
        // Individual thread sync failure - continue with others
      }
    }

    // Download remote threads
    final remoteThreads = await _userCollection('threads').get();
    for (final doc in remoteThreads.docs) {
      final remoteThread = BrainstormThread.fromFirestore(doc.data());
      final localThread =
          await _threadService.getThreadByMemoId(remoteThread.memoId);

      if (localThread == null) {
        // New remote thread
        await _threadService.createThread(
          id: remoteThread.id,
          memoId: remoteThread.memoId,
          userId: remoteThread.userId,
          mode: remoteThread.mode,
        );
      }

      // Download messages for this thread
      final remoteMsgs = await _userCollection('threads')
          .doc(remoteThread.id)
          .collection('messages')
          .orderBy('timestamp')
          .get();

      final localMsgs = await _threadService.getMessages(remoteThread.id);
      final localTimestamps =
          localMsgs.map((m) => m.timestamp.toIso8601String()).toSet();

      for (final msgDoc in remoteMsgs.docs) {
        final data = msgDoc.data();
        final ts = data['timestamp'] as String;
        if (!localTimestamps.contains(ts)) {
          await _threadService.addMessage(
            threadId: remoteThread.id,
            role: data['role'] as String,
            content: data['content'] as String,
          );
        }
      }
    }
  }
}

enum SyncState { idle, syncing, error }

// ---- PROVIDERS ----

final syncServiceProvider = Provider<SyncService?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;

  final memoService = ref.watch(memoServiceProvider);
  final threadService = ref.watch(threadServiceProvider);

  final service = SyncService(
    memoService: memoService,
    threadService: threadService,
    userId: user.uid,
  );
  service.startSync();

  ref.onDispose(() => service.stopSync());
  return service;
});

final connectivityProvider = StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

final isOnlineProvider = Provider<bool>((ref) {
  final connectivity = ref.watch(connectivityProvider);
  return connectivity.when(
    data: (results) => results.any((r) => r != ConnectivityResult.none),
    loading: () => true,
    error: (_, __) => false,
  );
});

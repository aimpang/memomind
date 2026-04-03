import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../models/brainstorm_thread.dart';
import '../services/claude_service.dart';
import '../services/thread_service.dart';
import '../../../shared/services/database_service.dart';

final threadServiceProvider = Provider<ThreadService>((ref) {
  final isar = ref.watch(databaseProvider);
  return ThreadService(isar);
});

final claudeServiceProvider = Provider<ClaudeService>((ref) {
  return ClaudeService();
});

final threadByMemoProvider =
    FutureProvider.family<BrainstormThread?, String>((ref, memoId) {
  final threadService = ref.watch(threadServiceProvider);
  return threadService.getThreadByMemoId(memoId);
});

final threadMessagesProvider =
    StreamProvider.family<List<Message>, String>((ref, threadId) {
  final threadService = ref.watch(threadServiceProvider);
  return threadService.watchMessages(threadId);
});

/// Reactive streaming text provider
final streamingTextProvider = StateProvider<String>((ref) => '');

/// Current usage info
final usageProvider = StateProvider<UsageInfo?>((ref) => null);

class BrainstormState {
  final bool isLoading;
  final String? error;
  final bool isLimitReached;

  const BrainstormState({
    this.isLoading = false,
    this.error,
    this.isLimitReached = false,
  });
}

class BrainstormNotifier extends StateNotifier<BrainstormState> {
  final ThreadService _threadService;
  final ClaudeService _claudeService;
  final String? _userId;
  final StateController<String> _streamingController;
  final StateController<UsageInfo?> _usageController;

  BrainstormNotifier(
    this._threadService,
    this._claudeService,
    this._userId,
    this._streamingController,
    this._usageController,
  ) : super(const BrainstormState()) {
    _loadUsage();
  }

  Future<void> _loadUsage() async {
    try {
      final usage = await _claudeService.getUsage();
      _usageController.state = usage;
    } catch (_) {
      // Non-critical - usage will update after first brainstorm
    }
  }

  Future<BrainstormThread> getOrCreateThread(
      String memoId, ThreadMode mode) async {
    var thread = await _threadService.getThreadByMemoId(memoId);
    if (thread == null) {
      thread = await _threadService.createThread(
        memoId: memoId,
        userId: _userId ?? '',
        mode: mode,
      );
    }
    return thread;
  }

  Future<void> sendMessage({
    required String threadId,
    required String userMessage,
    required String memoContext,
    required bool isStructured,
  }) async {
    state = const BrainstormState(isLoading: true);
    _streamingController.state = '';

    try {
      // Save user message locally
      await _threadService.addMessage(
        threadId: threadId,
        role: 'user',
        content: userMessage,
      );

      // Build message history
      final messages = await _threadService.getMessages(threadId);
      final apiMessages = <Map<String, String>>[];

      if (messages.length <= 1) {
        apiMessages.add({
          'role': 'user',
          'content':
              'Here is my memo/idea:\n\n$memoContext\n\nPlease brainstorm on this.',
        });
      }

      for (final msg in messages) {
        apiMessages.add({
          'role': msg.role,
          'content': msg.content,
        });
      }

      // Call Cloud Function (no streaming - callable doesn't support it)
      // Show a placeholder while waiting
      _streamingController.state = 'Thinking...';

      final result = await _claudeService.sendMessage(
        messages: apiMessages,
        isStructured: isStructured,
      );

      // Update usage info
      _usageController.state = result.usage;

      // Save assistant response
      await _threadService.addMessage(
        threadId: threadId,
        role: 'assistant',
        content: result.text,
      );

      _streamingController.state = '';
      state = const BrainstormState();
    } on LimitReachedException catch (e) {
      _streamingController.state = '';
      // Parse the JSON error message
      try {
        final errorData = jsonDecode(e.message) as Map<String, dynamic>;
        state = BrainstormState(
          error: errorData['message'] as String?,
          isLimitReached: true,
        );
      } catch (_) {
        state = BrainstormState(error: e.message, isLimitReached: true);
      }
    } catch (e) {
      _streamingController.state = '';
      state = BrainstormState(error: _friendlyError(e));
    }
  }

  String _friendlyError(dynamic e) {
    final msg = e.toString();
    if (msg.contains('sign in')) return 'Please sign in to brainstorm.';
    if (msg.contains('SocketException') || msg.contains('Connection'))
      return 'No internet connection. Please check your network.';
    if (msg.contains('timeout') || msg.contains('Timeout'))
      return 'Request timed out. Please try again.';
    return msg.length > 120 ? '${msg.substring(0, 120)}...' : msg;
  }
}

final brainstormNotifierProvider =
    StateNotifierProvider<BrainstormNotifier, BrainstormState>((ref) {
  final threadService = ref.watch(threadServiceProvider);
  final claudeService = ref.watch(claudeServiceProvider);
  final userId = ref.watch(currentUserProvider)?.uid;
  final streamingController = ref.watch(streamingTextProvider.notifier);
  final usageController = ref.watch(usageProvider.notifier);
  return BrainstormNotifier(
    threadService,
    claudeService,
    userId,
    streamingController,
    usageController,
  );
});

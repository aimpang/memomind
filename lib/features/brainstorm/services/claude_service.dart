import 'dart:async';
import 'package:cloud_functions/cloud_functions.dart';

class UsageInfo {
  final int used;
  final int limit;
  final String tier;
  final int remaining;

  UsageInfo({
    required this.used,
    required this.limit,
    required this.tier,
    required this.remaining,
  });

  factory UsageInfo.fromMap(Map<String, dynamic> map) {
    return UsageInfo(
      used: map['used'] as int? ?? 0,
      limit: map['limit'] as int? ?? 5,
      tier: map['tier'] as String? ?? 'free',
      remaining: map['remaining'] as int? ?? 0,
    );
  }

  bool get isLimitReached => remaining <= 0;
  bool get isFree => tier == 'free';
  bool get isPremium => tier == 'premium';
}

class BrainstormResult {
  final String text;
  final UsageInfo usage;

  BrainstormResult({required this.text, required this.usage});
}

class ClaudeService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  /// Send a brainstorm request via Cloud Function.
  /// No API key needed - auth is handled by Firebase.
  Future<BrainstormResult> sendMessage({
    required List<Map<String, String>> messages,
    required bool isStructured,
  }) async {
    try {
      final callable = _functions.httpsCallable(
        'brainstorm',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 120)),
      );

      final result = await callable.call({
        'messages': messages,
        'isStructured': isStructured,
      });

      final data = Map<String, dynamic>.from(result.data);
      return BrainstormResult(
        text: data['text'] as String,
        usage: UsageInfo.fromMap(Map<String, dynamic>.from(data['usage'])),
      );
    } on FirebaseFunctionsException catch (e) {
      throw _parseFirebaseError(e);
    }
  }

  /// Get current usage info for the user.
  Future<UsageInfo> getUsage() async {
    try {
      final callable = _functions.httpsCallable('getUsage');
      final result = await callable.call();
      return UsageInfo.fromMap(Map<String, dynamic>.from(result.data));
    } on FirebaseFunctionsException catch (e) {
      throw _parseFirebaseError(e);
    }
  }

  Exception _parseFirebaseError(FirebaseFunctionsException e) {
    final message = e.message ?? 'Something went wrong';

    if (e.code == 'unauthenticated') {
      return Exception('Please sign in to brainstorm.');
    }
    if (e.code == 'resource-exhausted') {
      // Try to parse the structured limit error
      try {
        if (message.contains('LIMIT_REACHED')) {
          return LimitReachedException(message);
        }
      } catch (_) {}
      return Exception(message);
    }
    if (e.code == 'invalid-argument') {
      return Exception('Invalid request. Please try again.');
    }
    return Exception(message);
  }
}

/// Thrown when user hits their daily brainstorm limit.
class LimitReachedException implements Exception {
  final String message;
  LimitReachedException(this.message);

  @override
  String toString() => message;
}

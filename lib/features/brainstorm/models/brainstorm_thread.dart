import 'package:isar/isar.dart';

part 'brainstorm_thread.g.dart';

@collection
class BrainstormThread {
  Id isarId = Isar.autoIncrement;

  @Index(unique: true)
  late String id;

  @Index()
  late String memoId;

  late String userId;

  @enumerated
  late ThreadMode mode;

  late DateTime createdAt;
  late DateTime updatedAt;

  @enumerated
  late ThreadSyncStatus syncStatus;

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'memoId': memoId,
      'userId': userId,
      'mode': mode.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  static BrainstormThread fromFirestore(Map<String, dynamic> data) {
    return BrainstormThread()
      ..id = data['id'] as String
      ..memoId = data['memoId'] as String
      ..userId = data['userId'] as String
      ..mode = ThreadMode.values.byName(data['mode'] ?? 'freeform')
      ..createdAt = DateTime.parse(data['createdAt'] as String)
      ..updatedAt = DateTime.parse(data['updatedAt'] as String)
      ..syncStatus = ThreadSyncStatus.synced;
  }
}

@collection
class Message {
  Id isarId = Isar.autoIncrement;

  @Index()
  late String threadId;

  late String role; // 'user' or 'assistant'
  late String content;
  late DateTime timestamp;

  Map<String, dynamic> toFirestore() {
    return {
      'threadId': threadId,
      'role': role,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  static Message fromFirestore(Map<String, dynamic> data) {
    return Message()
      ..threadId = data['threadId'] as String
      ..role = data['role'] as String
      ..content = data['content'] as String
      ..timestamp = DateTime.parse(data['timestamp'] as String);
  }
}

enum ThreadMode {
  freeform,
  structured,
}

enum ThreadSyncStatus {
  synced,
  pending,
  conflict,
}

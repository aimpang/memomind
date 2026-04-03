import 'package:isar/isar.dart';

part 'memo.g.dart';

@collection
class Memo {
  Id isarId = Isar.autoIncrement;

  @Index(unique: true)
  late String id;

  @Index()
  late String userId;

  late String title;
  late String body;
  late List<String> tags;

  @enumerated
  late MemoMode mode;

  late DateTime createdAt;
  late DateTime updatedAt;

  @enumerated
  late SyncStatus syncStatus;

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'body': body,
      'tags': tags,
      'mode': mode.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  static Memo fromFirestore(Map<String, dynamic> data) {
    return Memo()
      ..id = data['id'] as String
      ..userId = data['userId'] as String
      ..title = data['title'] as String
      ..body = data['body'] as String
      ..tags = List<String>.from(data['tags'] ?? [])
      ..mode = MemoMode.values.byName(data['mode'] ?? 'freeform')
      ..createdAt = DateTime.parse(data['createdAt'] as String)
      ..updatedAt = DateTime.parse(data['updatedAt'] as String)
      ..syncStatus = SyncStatus.synced;
  }
}

enum MemoMode {
  freeform,
  structured,
}

enum SyncStatus {
  synced,
  pending,
  conflict,
}

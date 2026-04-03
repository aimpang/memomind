/// Platform-independent memo model (no Isar dependency)
enum MemoMode { freeform, structured }

enum SyncStatusEnum { synced, pending, conflict }

class MemoData {
  final String id;
  final String userId;
  String title;
  String body;
  List<String> tags;
  MemoMode mode;
  final DateTime createdAt;
  DateTime updatedAt;
  SyncStatusEnum syncStatus;

  MemoData({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.tags,
    required this.mode,
    required this.createdAt,
    required this.updatedAt,
    required this.syncStatus,
  });

  MemoData copyWith({
    String? id,
    String? userId,
    String? title,
    String? body,
    List<String>? tags,
    MemoMode? mode,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatusEnum? syncStatus,
  }) {
    return MemoData(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      body: body ?? this.body,
      tags: tags ?? this.tags,
      mode: mode ?? this.mode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}

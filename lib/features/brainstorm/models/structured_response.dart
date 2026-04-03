import 'dart:convert';

class StructuredResponse {
  final List<Idea> ideas;
  final List<ProCon> prosCons;
  final List<ActionItem> actionItems;
  final List<String> questions;

  StructuredResponse({
    required this.ideas,
    required this.prosCons,
    required this.actionItems,
    required this.questions,
  });

  factory StructuredResponse.fromJson(Map<String, dynamic> json) {
    return StructuredResponse(
      ideas: (json['ideas'] as List?)
              ?.map((e) => Idea.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      prosCons: (json['pros_cons'] as List?)
              ?.map((e) => ProCon.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      actionItems: (json['action_items'] as List?)
              ?.map((e) => ActionItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      questions: List<String>.from(json['questions'] ?? []),
    );
  }

  static StructuredResponse? tryParse(String content) {
    try {
      final json = jsonDecode(content) as Map<String, dynamic>;
      return StructuredResponse.fromJson(json);
    } catch (_) {
      return null;
    }
  }
}

class Idea {
  final String title;
  final String description;
  final String? category;

  Idea({required this.title, required this.description, this.category});

  factory Idea.fromJson(Map<String, dynamic> json) {
    return Idea(
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String?,
    );
  }
}

class ProCon {
  final String topic;
  final List<String> pros;
  final List<String> cons;

  ProCon({required this.topic, required this.pros, required this.cons});

  factory ProCon.fromJson(Map<String, dynamic> json) {
    return ProCon(
      topic: json['topic'] as String,
      pros: List<String>.from(json['pros'] ?? []),
      cons: List<String>.from(json['cons'] ?? []),
    );
  }
}

class ActionItem {
  final String task;
  final String? priority;
  bool isCompleted;

  ActionItem({
    required this.task,
    this.priority,
    this.isCompleted = false,
  });

  factory ActionItem.fromJson(Map<String, dynamic> json) {
    return ActionItem(
      task: json['task'] as String,
      priority: json['priority'] as String?,
      isCompleted: json['is_completed'] as bool? ?? false,
    );
  }
}

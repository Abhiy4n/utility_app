class TodoRecord {
  const TodoRecord({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.dueAt,
    required this.isCompleted,
    required this.iconKey,
  });

  final String id;
  final String title;
  final String? description;
  final String priority;
  final DateTime? dueAt;
  final bool isCompleted;
  final String? iconKey;
}

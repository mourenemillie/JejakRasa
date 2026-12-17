enum NotificationType { order, pickup, info }

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final DateTime createdAt;
  final bool isRead;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  NotificationModel copyWith({bool? isRead}) => NotificationModel(
    id: id,
    title: title,
    body: body,
    type: type,
    createdAt: createdAt,
    isRead: isRead ?? this.isRead,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'type': type.name,
    'created_at': createdAt.toIso8601String(),
    'is_read': isRead,
  };

  factory NotificationModel.fromJson(Map<String, dynamic> j) =>
      NotificationModel(
        id: j['id']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        body: j['body']?.toString() ?? '',
        type: NotificationType.values.firstWhere(
          (t) => t.name == j['type'],
          orElse: () => NotificationType.info,
        ),
        createdAt:
            DateTime.tryParse(j['created_at']?.toString() ?? '') ??
            DateTime.now(),
        isRead: j['is_read'] == true,
      );
}
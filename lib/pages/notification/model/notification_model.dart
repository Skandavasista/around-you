import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final String postId;
  final String postType;
  final String notificationType;
  final bool read;
  final DateTime timestamp;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.postId,
    required this.postType,
    required this.notificationType,
    required this.read,
    required this.timestamp,
  });

  factory NotificationModel.fromDoc(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    final value = data['timestamp'];
    final timestamp = value is Timestamp
        ? value.toDate()
        : value is DateTime
            ? value
            : DateTime.tryParse(value is String ? value : '');
    return NotificationModel(
      id: doc.id,
      title: data['title']?.toString() ?? '',
      body: (data['body'] ?? data['message'])?.toString() ?? '',
      postId: (data['post_id'] ?? data['postId'])?.toString() ?? '',
      postType: (data['post_type'] ?? data['postType'])?.toString() ?? '',
      notificationType: (data['notificationType'] ?? data['notification_type'])?.toString() ?? '',
      read: data['read'] == true,
      timestamp: timestamp ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  NotificationModel copyWith({
    String? id,
    String? title,
    String? body,
    String? postId,
    String? postType,
    String? notificationType,
    bool? read,
    DateTime? timestamp,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      postId: postId ?? this.postId,
      postType: postType ?? this.postType,
      notificationType: notificationType ?? this.notificationType,
      read: read ?? this.read,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}


import 'dart:convert';

List<CommentModel> commentModelFromJson(String str) =>
    List<CommentModel>.from(
      json.decode(str).map((x) => CommentModel.fromJson(x)),
    );

String commentModelToJson(List<CommentModel> data) =>
    json.encode(
      List<dynamic>.from(data.map((x) => x.toJson())),
    );

class CommentModel {
  final String? commentId;
  final String? parentCommentId;
  final String? commentText;
  final String? userId;
  final String? language;
  final String? entityName;
  final String? entityFullname;
  final String? postId;
  final String? profilePic;
  final DateTime? datetime;
  final String? entityType;
  final List<CommentModel>? replies;
  final String? entityId;
  final bool? orgIsVerified;
  final bool? blogIsVerified;

  // Phase 8 - Comments and Replies V2
  final int? replyCount;

  CommentModel({
    this.commentId,
    this.parentCommentId,
    this.commentText,
    this.userId,
    this.language,
    this.entityName,
    this.entityFullname,
    this.postId,
    this.profilePic,
    this.datetime,
    this.replies,
    this.entityId,
    this.entityType,
    this.orgIsVerified,
    this.blogIsVerified,
    this.replyCount,
  });

  // Number of replies currently loaded.
  int get loadedReplyCount => replies?.length ?? 0;

  // Total replies reported by the backend.
  int get totalReplyCount => replyCount ?? loadedReplyCount;

  // Whether additional replies are available.
  bool get hasMoreReplies => totalReplyCount > loadedReplyCount;

  int get remainingReplyCount =>
      hasMoreReplies ? totalReplyCount - loadedReplyCount : 0;

  CommentModel copyWith({
    String? commentId,
    String? parentCommentId,
    String? commentText,
    String? userId,
    String? language,
    String? entityName,
    String? entityFullname,
    String? postId,
    String? profilePic,
    DateTime? datetime,
    List<CommentModel>? replies,
    String? entityId,
    String? entityType,
    bool? orgIsVerified,
    bool? blogIsVerified,
    int? replyCount,
  }) =>
      CommentModel(
        commentId: commentId ?? this.commentId,
        parentCommentId: parentCommentId ?? this.parentCommentId,
        commentText: commentText ?? this.commentText,
        userId: userId ?? this.userId,
        language: language ?? this.language,
        entityName: entityName ?? this.entityName,
        entityFullname: entityFullname ?? this.entityFullname,
        postId: postId ?? this.postId,
        profilePic: profilePic ?? this.profilePic,
        datetime: datetime ?? this.datetime,
        replies: replies ?? this.replies,
        entityId: entityId ?? this.entityId,
        entityType: entityType ?? this.entityType,
        orgIsVerified: orgIsVerified ?? this.orgIsVerified,
        blogIsVerified: blogIsVerified ?? this.blogIsVerified,
        replyCount: replyCount ?? this.replyCount,
      );

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final rawReplies = json['replies'];

    final parsedReplies = rawReplies is List
        ? rawReplies
            .whereType<Map>()
            .map(
              (item) => CommentModel.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList()
        : <CommentModel>[];

    final rawCount = json['reply_count'];

    final parsedCount = rawCount is int
        ? rawCount
        : int.tryParse(rawCount?.toString() ?? '');

    return CommentModel(
      commentId: json['comment_id'],
      parentCommentId: json['parent_comment_id'],
      commentText: json['comment_text'],
      userId: json['user_id'],
      language: json['language'],
      entityName: json['entity_name'],
      entityFullname: json['entity_fullname'],
      postId: json['post_id'],
      profilePic: json['profile_pic'],
      datetime: DateTime.tryParse(
        json['datetime']?.toString() ?? '',
      ),
      replies: parsedReplies,
      entityId: json['entity_id'],
      entityType: json['entity_type'],
      orgIsVerified: json['org_is_verified'],
      blogIsVerified: json['blog_is_verified'],
      replyCount: parsedCount != null && parsedCount >= 0
          ? parsedCount
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'comment_id': commentId,
        'parent_comment_id': parentCommentId,
        'comment_text': commentText,
        'user_id': userId,
        'language': language,
        'entity_name': entityName,
        'entity_fullname': entityFullname,
        'post_id': postId,
        'profile_pic': profilePic,
        'datetime': datetime?.toIso8601String(),
        'replies': replies == null
            ? []
            : List<dynamic>.from(
                replies!.map((x) => x.toJson()),
              ),
        'entity_id': entityId,
        'entity_type': entityType,
        'org_is_verified': orgIsVerified,
        'blog_is_verified': blogIsVerified,
        'reply_count': totalReplyCount,
      };
}

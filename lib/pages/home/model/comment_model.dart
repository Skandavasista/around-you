// To parse this JSON data, do
//
//     final commentModel = commentModelFromJson(jsonString);

import 'dart:convert';

List<CommentModel> commentModelFromJson(String str) => List<CommentModel>.from(
  json.decode(str).map((x) => CommentModel.fromJson(x)),
);

String commentModelToJson(List<CommentModel> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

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
  });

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
  }) => CommentModel(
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
  );

  factory CommentModel.fromJson(Map<String, dynamic> json) => CommentModel(
    commentId: json["comment_id"],
    parentCommentId: json["parent_comment_id"],
    commentText: json["comment_text"],
    userId: json["user_id"],
    language: json["language"],
    entityName: json["entity_name"],
    entityFullname: json["entity_fullname"],
    postId: json["post_id"],
    profilePic: json["profile_pic"],
    datetime:
        json["datetime"] != null ? DateTime.tryParse(json["datetime"]) : null,
    replies:
        json["replies"] == null
            ? []
            : List<CommentModel>.from(
              json["replies"]!.map((x) => CommentModel.fromJson(x)),
            ),
    entityId: json['entity_id'],
    entityType: json['entity_type'],
    orgIsVerified: json['org_is_verified'],
    blogIsVerified: json['blog_is_verified'],
  );

  Map<String, dynamic> toJson() => {
    "comment_id": commentId,
    "parent_comment_id": parentCommentId,
    "comment_text": commentText,
    "user_id": userId,
    "language": language,
    "entity_name": entityName,
    "entity_fullname": entityFullname,
    "post_id": postId,
    "profile_pic": profilePic,
    "datetime": datetime?.toIso8601String(),
    "replies":
        replies == null
            ? []
            : List<dynamic>.from(replies!.map((x) => x.toJson())),
    'entity_id': entityId,
    'entity_type': entityType,
    'org_is_verified': orgIsVerified,
    'blog_is_verified': blogIsVerified,
  };
}

class UserCommentModel {
  final String commentId;
  final String postId;
  final String userId;
  final String commentText;
  final String? mediaFiles;

  UserCommentModel({
    required this.commentId,
    required this.postId,
    required this.userId,
    required this.commentText,
    this.mediaFiles,
  });

  factory UserCommentModel.fromJson(Map<String, dynamic> json) {
    return UserCommentModel(
      commentId: json['comment_id'] ?? '',
      postId: json['post_id'] ?? '',
      userId: json['user_id'] ?? '',
      commentText: json['comment_text'] ?? '',
      mediaFiles: json['media_files'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'comment_id': commentId,
      'post_id': postId,
      'user_id': userId,
      'comment_text': commentText,
      'media_files': mediaFiles,
    };
  }
}

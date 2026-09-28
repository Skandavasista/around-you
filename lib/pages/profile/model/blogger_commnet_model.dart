class BloggerCommentModel {
  final String? commentId;
  final String? postId;
  final String? entityId;
  final String? commentText;
  final String? mediaFiles;

  BloggerCommentModel({
    this.commentId,
    this.postId,
    this.entityId,
    this.commentText,
    this.mediaFiles,
  });

  factory BloggerCommentModel.fromJson(Map<String, dynamic> json) {
    return BloggerCommentModel(
      commentId: json['comment_id'],
      postId: json['post_id'],
      entityId: json['entity_id'],
      commentText: json['comment_text'],
      mediaFiles: json['media_files'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'comment_id': commentId,
      'post_id': postId,
      'entity_id': entityId,
      'comment_text': commentText,
      'media_files': mediaFiles,
    };
  }
}

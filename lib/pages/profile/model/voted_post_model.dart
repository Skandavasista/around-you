class VotedPostModel {
  final String postId;
  final List<String> mediaFiles;

  VotedPostModel({required this.postId, required this.mediaFiles});

  factory VotedPostModel.fromJson(Map<String, dynamic> json) {
    return VotedPostModel(
      postId: json['post_id'] ?? '',
      mediaFiles: List<String>.from(json['media_files'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {'post_id': postId, 'media_files': mediaFiles};
  }
}

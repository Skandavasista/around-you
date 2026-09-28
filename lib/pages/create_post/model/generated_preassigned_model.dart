// To parse this JSON data, do
//

class GenratePreAssignedUrlModel {
  String? uploadUrl;
  String? publicUrl;

  GenratePreAssignedUrlModel({this.uploadUrl, this.publicUrl});

  GenratePreAssignedUrlModel copyWith({String? uploadUrl, String? publicUrl}) =>
      GenratePreAssignedUrlModel(
        uploadUrl: uploadUrl ?? this.uploadUrl,
        publicUrl: publicUrl ?? this.publicUrl,
      );

  factory GenratePreAssignedUrlModel.fromJson(Map<String, dynamic> json) =>
      GenratePreAssignedUrlModel(
        uploadUrl: json["upload_url"],
        publicUrl: json["public_url"],
      );

  Map<String, dynamic> toJson() => {
    "upload_url": uploadUrl,
    "public_url": publicUrl,
  };
}

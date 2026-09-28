import 'dart:convert';

SuggestionPostsModel suggestionPostsModelFromJson(String str) =>
    SuggestionPostsModel.fromJson(json.decode(str));

String suggestionPostsModelToJson(SuggestionPostsModel data) =>
    json.encode(data.toJson());

class SuggestionPostsModel {
  final List<SuggestionPost>? suggestionPosts;

  SuggestionPostsModel({this.suggestionPosts});

  factory SuggestionPostsModel.fromJson(Map<String, dynamic> json) =>
      SuggestionPostsModel(
        suggestionPosts:
            json["suggestion_posts"] == null
                ? []
                : List<SuggestionPost>.from(
                  json["suggestion_posts"].map(
                    (x) => SuggestionPost.fromJson(x),
                  ),
                ),
      );

  Map<String, dynamic> toJson() => {
    "suggestion_posts":
        suggestionPosts == null
            ? []
            : List<dynamic>.from(suggestionPosts!.map((x) => x.toJson())),
  };
}

class SuggestionPost {
  final double? latitude;
  final double? longitude;
  final String? placeName;

  SuggestionPost({this.latitude, this.longitude, this.placeName});

  factory SuggestionPost.fromJson(Map<String, dynamic> json) => SuggestionPost(
    latitude: (json["latitude"] as num?)?.toDouble(),
    longitude: (json["longitude"] as num?)?.toDouble(),
    placeName: json["place_name"],
  );

  Map<String, dynamic> toJson() => {
    "latitude": latitude,
    "longitude": longitude,
    "place_name": placeName,
  };
}

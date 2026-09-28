class SuggestUserNameModel {
  List<String>? suggestions;

  SuggestUserNameModel({this.suggestions});

  SuggestUserNameModel copyWith({List<String>? suggestions}) =>
      SuggestUserNameModel(suggestions: suggestions ?? this.suggestions);

  factory SuggestUserNameModel.fromJson(Map<String, dynamic> json) =>
      SuggestUserNameModel(
        suggestions:
            json["suggestions"] == null
                ? []
                : List<String>.from(json["suggestions"]!.map((x) => x)),
      );

  Map<String, dynamic> toJson() => {
    "suggestions":
        suggestions == null
            ? []
            : List<dynamic>.from(suggestions!.map((x) => x)),
  };
}

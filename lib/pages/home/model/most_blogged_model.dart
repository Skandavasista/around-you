class PlaceModel {
  final String? placeName;
  final int? totalBloggers;
  final int? weightedAverageRating;
  final String? mediaFiles;
  final double? latitude;
  final double? longitude;
  final double? googleDistanceKm;

  PlaceModel({
    this.placeName,
    this.totalBloggers,
    this.weightedAverageRating,
    this.mediaFiles,
    this.latitude,
    this.longitude,
    this.googleDistanceKm,
  });

  factory PlaceModel.fromJson(Map<String, dynamic> json) => PlaceModel(
    placeName: json["place_name"],
    totalBloggers: json["total_bloggers"],
    weightedAverageRating:
        (json["weighted_average_rating"] is double)
            ? (json["weighted_average_rating"] as double).toInt()
            : json["weighted_average_rating"] as int?,
    mediaFiles: json["media_files"],
    latitude: json["latitude"]?.toDouble(),
    longitude: json["longitude"]?.toDouble(),
    googleDistanceKm: json["Google_Distance_Km"]?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    "place_name": placeName,
    "total_bloggers": totalBloggers,
    "weighted_average_rating": weightedAverageRating,
    "media_files": mediaFiles,
    "latitude": latitude,
    "longitude": longitude,
    "Google_Distance_Km": googleDistanceKm,
  };
}

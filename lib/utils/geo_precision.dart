/// How many decimal places a coordinate is sent to the API with.
///
/// Seven places is roughly 1.1 cm at the equator, far finer than consumer GPS
/// can resolve — a good fix is accurate to a few metres. Sending a raw `double`
/// meant up to 15 places went out, so everything past the seventh was
/// floating-point noise dressed up as precision.
const int coordinateDecimals = 7;

/// Rounding applied to every latitude and longitude leaving the app.
///
/// Declared on `double?` so the nullable repository parameters and the
/// non-nullable create-post ones can both use it without two spellings.
///
/// Deliberately not reusing `truncateToDecimalPlaces` from common_extentions:
/// that truncates rather than rounds (12.99999999999 would become 12.9999999
/// instead of 13.0) and scales by `pow(10, n)`, which adds error of its own.
extension CoordinatePrecision on double? {
  /// This coordinate rounded to [coordinateDecimals] decimal places.
  ///
  /// Stays a `double` rather than becoming a formatted string, because the API
  /// takes latitude and longitude as JSON numbers — handing it a string would
  /// change the request shape.
  ///
  /// Values already shorter than seven places come back unchanged: 12.9629
  /// stays 12.9629, not 12.9629000.
  double? get asApiCoordinate {
    final value = this;
    if (value == null) return null;
    // toStringAsFixed renders these as "NaN" and "Infinity", which would parse
    // back or throw depending on the platform. Pass them through untouched and
    // leave them to the null and zero guards the call sites already apply,
    // rather than inventing a coordinate here.
    if (value.isNaN || value.isInfinite) return value;
    return double.parse(value.toStringAsFixed(coordinateDecimals));
  }
}

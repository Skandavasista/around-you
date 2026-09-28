enum Flavor {
  dev,
  staging,
  prod,
}

class FlavorConfig {
  final Flavor flavor;
  static final FlavorConfig _instance =
      FlavorConfig._internal(Flavor.staging); // Default to staging
  factory FlavorConfig({required Flavor flavor}) {
    return _instance;
  }
  FlavorConfig._internal(this.flavor);
  static FlavorConfig get instance {
    return _instance;
  }

  static bool isDev() => _instance.flavor == Flavor.dev;
  static bool isStaging() => _instance.flavor == Flavor.staging;
  static bool isProd() => _instance.flavor == Flavor.prod;
}

import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Required on iOS, unlike Android.
    //
    // The Google Maps SDK for iOS must be given its key here, before any map
    // view is created, or it raises "Google Maps SDK for iOS must be
    // initialized via [GMSServices provideAPIKey:] prior to use" the moment a
    // GoogleMap widget is built - which is every map screen in the app
    // (location search, travel map, create-post picker).
    //
    // Android needs no equivalent call: the key is declared as a
    // com.google.android.geo.API_KEY meta-data entry in AndroidManifest.xml
    // and the SDK reads it from there, which is why maps work on Android and
    // not here.
    //
    // This is a dedicated iOS key, restricted to bundle com.arounds.you and
    // to Maps SDK for iOS. It is deliberately NOT the key in .env - that one
    // is used by GoogleMapsPlaces for web-service calls made from Dart, which
    // carry no iOS app identity and would be rejected by an iOS restriction.
    GMSServices.provideAPIKey("AIzaSyBJK92rcyWeVg1Gk64goCFL2EkoZRabJpY")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

/// UIScene adoption, required by the iOS 26+ SDK.
///
/// Building against that SDK without a scene manifest makes UIKit abort at
/// launch — the brk #0 inside
/// _UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption, reported as
/// "UIScene life cycle is required for apps built with this SDK".
///
/// FlutterSceneDelegate does all the work and ships in the engine this project
/// already uses, so no Flutter upgrade is needed. Info.plist points
/// UISceneDelegateClassName at $(PRODUCT_MODULE_NAME).SceneDelegate.
///
/// Declared here rather than in its own SceneDelegate.swift so that the Xcode
/// project file does not have to be hand-edited to add a source file to the
/// Runner target; Swift does not require one class per file.
@objc class SceneDelegate: FlutterSceneDelegate {
}

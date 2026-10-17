// import 'dart:async' show unawaited;

// import 'package:around_you/pages/bottom_navigation/domain/bottom_navigation_state.dart';
// import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
// import 'package:around_you/responsive/app_screen_util.dart';
// import 'package:around_you/shared/extensions/common_extentions.dart';
// import 'package:around_you/style/constants/app_colors.dart';
// import 'package:around_you/style/constants/custom_text_style.dart';
// import 'package:flutter/foundation.dart' show kIsWeb;
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:webview_flutter/webview_flutter.dart';
// import 'package:webview_flutter_android/webview_flutter_android.dart';

// class AroundYouChatWebViewScreen extends StatefulWidget {
//   const AroundYouChatWebViewScreen({super.key});

//   static const String _chatUrl = 'https://www.aroundyou.co.in/chat';

//   @override
//   State<AroundYouChatWebViewScreen> createState() =>
//       _AroundYouChatWebViewScreenState();
// }

// class _AroundYouChatWebViewScreenState extends State<AroundYouChatWebViewScreen>
//     with WidgetsBindingObserver {
//   static const Duration _clearAfterInactivity = Duration(minutes: 10);

//   late WebViewController _controller;
//   bool _isLoading = true;
//   DateTime? _leftAiAt;
//   bool _wasAiTabSelected = false;

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addObserver(this);

//     _initWebView();

//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if (!mounted) return;
//       final navState = context.read<BottomNavigationCubit>().state;
//       _wasAiTabSelected = _isAiTabSelected(
//         navState.selectedIndex,
//         navState.isUser,
//       );
//     });
//   }

//   void _initWebView() {
//     _controller =
//         WebViewController()
//           ..setJavaScriptMode(JavaScriptMode.unrestricted)
//           ..setNavigationDelegate(
//             NavigationDelegate(
//               onNavigationRequest: (request) async {
//                 return _handleWebViewNavigationRequest(request.url);
//               },
//               onPageStarted: (_) {
//                 if (mounted) setState(() => _isLoading = true);
//               },
//               onPageFinished: (_) {
//                 if (mounted) setState(() => _isLoading = false);
//               },
//               onWebResourceError: (_) {
//                 if (mounted) setState(() => _isLoading = false);
//               },
//             ),
//           )
//           ..loadRequest(Uri.parse(AroundYouChatWebViewScreen._chatUrl));

//     if (!kIsWeb) {
//       final platform = _controller.platform;
//       if (platform is AndroidWebViewController) {
//         unawaited(platform.setUseWideViewPort(true));
//         unawaited(_configureAndroidGeolocation(platform));
//       }
//     }
//   }

//   /// ✅ Android Geolocation Permission Bridge
//   Future<void> _configureAndroidGeolocation(
//     AndroidWebViewController platform,
//   ) async {
//     await platform.setGeolocationEnabled(true);

//     await platform.setGeolocationPermissionsPromptCallbacks(
//       onShowPrompt: (request) async {
//         final serviceEnabled =
//             await Permission.locationWhenInUse.serviceStatus.isEnabled;

//         var status = await Permission.locationWhenInUse.status;

//         if (status.isDenied) {
//           status = await Permission.locationWhenInUse.request();
//         }

//         final granted = status.isGranted && serviceEnabled;

//         return GeolocationPermissionsResponse(
//           allow: granted,
//           retain: false, // 🔥 IMPORTANT FIX
//         );
//       },
//     );
//   }

//   /// ✅ Reload when user enables location again
//   Future<void> _checkAndReloadIfLocationEnabled() async {
//     final serviceEnabled =
//         await Permission.locationWhenInUse.serviceStatus.isEnabled;
//     final status = await Permission.locationWhenInUse.status;

//     if (serviceEnabled && status.isGranted) {
//       await _controller.reload();
//     }
//   }

//   /// ✅ Lifecycle handler (MOST IMPORTANT)
//   @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     if (state == AppLifecycleState.resumed) {
//       _checkAndReloadIfLocationEnabled();
//     }
//   }

//   Future<NavigationDecision> _handleWebViewNavigationRequest(String url) async {
//     final lower = url.toLowerCase();

//     if (lower.startsWith('http://') || lower.startsWith('https://')) {
//       return NavigationDecision.navigate;
//     }

//     if (lower.startsWith('intent:')) {
//       await _launchIntentExternally(url);
//       return NavigationDecision.prevent;
//     }

//     final uri = Uri.tryParse(url);
//     if (uri == null) return NavigationDecision.prevent;

//     try {
//       if (await canLaunchUrl(uri)) {
//         await launchUrl(uri, mode: LaunchMode.externalApplication);
//       }
//     } catch (_) {}

//     return NavigationDecision.prevent;
//   }

//   Future<void> _launchIntentExternally(String intentUrl) async {
//     final uri = Uri.tryParse(intentUrl);
//     if (uri == null) return;

//     try {
//       if (await canLaunchUrl(uri)) {
//         await launchUrl(uri, mode: LaunchMode.externalApplication);
//       }
//     } catch (_) {}
//   }

//   bool _isAiTabSelected(int selectedIndex, bool isUser) {
//     final aiTabIndex = isUser ? 2 : 1;
//     return selectedIndex == aiTabIndex;
//   }

//   Future<void> _clearChatSessionAndReload() async {
//     try {
//       if (mounted) setState(() => _isLoading = true);

//       await _controller.clearCache();
//       await _controller.clearLocalStorage();
//       await WebViewCookieManager().clearCookies();

//       await _controller.loadRequest(
//         Uri.parse(AroundYouChatWebViewScreen._chatUrl),
//       );
//     } catch (_) {}
//   }

//   Future<void> _onBottomNavChanged({
//     required int selectedIndex,
//     required bool isUser,
//   }) async {
//     final isAiTabSelected = _isAiTabSelected(selectedIndex, isUser);

//     if (_wasAiTabSelected && !isAiTabSelected) {
//       _leftAiAt = DateTime.now();
//     } else if (!_wasAiTabSelected && isAiTabSelected) {
//       final leftAt = _leftAiAt;
//       if (leftAt != null &&
//           DateTime.now().difference(leftAt) >= _clearAfterInactivity) {
//         await _clearChatSessionAndReload();
//       }
//       _leftAiAt = null;
//     }

//     _wasAiTabSelected = isAiTabSelected;
//   }

//   @override
//   void dispose() {
//     WidgetsBinding.instance.removeObserver(this);
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = context.isDarkMode;

//     return BlocListener<BottomNavigationCubit, BottomNavigationState>(
//       listenWhen:
//           (previous, current) =>
//               previous.selectedIndex != current.selectedIndex ||
//               previous.isUser != current.isUser,
//       listener: (context, navState) {
//         unawaited(
//           _onBottomNavChanged(
//             selectedIndex: navState.selectedIndex,
//             isUser: navState.isUser,
//           ),
//         );
//       },
//       child: Scaffold(
//         backgroundColor: isDark ? Colors.black : AppColors.neutral09,
//         appBar: AppBar(
//           elevation: 0,
//           backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
//           centerTitle: true,
//           title: Text(
//             'Around You AI',
//             style: CustomTextStyle.heading3M(
//               color: isDark ? AppColors.neutral09 : AppColors.neutral01,
//             ),
//           ),
//         ),
//         body: Stack(
//           children: [
//             WebViewWidget(controller: _controller),
//             if (_isLoading)
//               Center(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     CircularProgressIndicator(color: AppColors.primary01),
//                     16.toVerticalSizedBox,
//                     Text(
//                       'Loading...',
//                       style: CustomTextStyle.body2R(
//                         color:
//                             isDark ? AppColors.neutral05 : AppColors.neutral04,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }
// ===========================================================================
// FILE: around_you_chat_webview_screen.dart (UPDATED WITH GOOGLE MAPS FIX)
// ===========================================================================
//
// WHAT CHANGED:
//   1. _handleWebViewNavigationRequest now intercepts Google Maps URLs
//      and opens them EXTERNALLY instead of loading inside WebView.
//   2. Added _isGoogleMapsUrl helper method.
//   3. Added MapsHandler JavaScript channel for explicit bridge calls from JS.
//
// SETUP REQUIRED:
//   - AndroidManifest.xml: add <queries> block (see bottom of file)
//   - iOS Info.plist: add LSApplicationQueriesSchemes (see bottom of file)
//   - No new packages needed (url_launcher already present)
//
// ===========================================================================

import 'dart:async';

import 'package:around_you/pages/bottom_navigation/domain/bottom_navigation_state.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/geo_precision.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

class AroundYouChatWebViewScreen extends StatefulWidget {
  const AroundYouChatWebViewScreen({super.key});

  static const String _chatUrl = 'https://www.aroundyou.co.in/chat';

  @override
  State<AroundYouChatWebViewScreen> createState() =>
      _AroundYouChatWebViewScreenState();
}

class _AroundYouChatWebViewScreenState extends State<AroundYouChatWebViewScreen>
    with WidgetsBindingObserver {
  static const Duration _clearAfterInactivity = Duration(minutes: 10);

  late WebViewController _controller;
  bool _isLoading = true;
  DateTime? _leftAiAt;
  bool _wasAiTabSelected = false;
  bool _locationWasDisabled = false;
  Timer? _loaderWatchdog;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initWebView();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navState = context.read<BottomNavigationCubit>().state;
      _wasAiTabSelected = _isAiTabSelected(
        navState.selectedIndex,
        navState.isUser,
      );
    });
  }

  Future<void> _initWebView() async {
    _controller =
        WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setNavigationDelegate(
            NavigationDelegate(
              onNavigationRequest: (request) async {
                return _handleWebViewNavigationRequest(request.url);
              },
              onPageStarted: (_) {
                if (mounted) setState(() => _isLoading = true);
                _startLoaderWatchdog();
              },
              onPageFinished: (_) {
                _loaderWatchdog?.cancel();
                if (mounted) setState(() => _isLoading = false);
              },
              onWebResourceError: (_) {
                _loaderWatchdog?.cancel();
                if (mounted) setState(() => _isLoading = false);
              },
            ),
          );

    // ─── AppBridge: JS → Flutter location channel ───
    _controller.addJavaScriptChannel(
      'AppBridge',
      onMessageReceived: (JavaScriptMessage message) async {
        if (message.message == 'getLocation') {
          await _handleGetLocationRequest();
        }
      },
    );

    // ─── MapsHandler: JS → Flutter maps channel (NEW) ───
    // script_ai.js sends maps URLs here when window.MapsHandler exists.
    // This opens Google Maps externally instead of inside the WebView.
    _controller.addJavaScriptChannel(
      'MapsHandler',
      onMessageReceived: (JavaScriptMessage message) async {
        final url = message.message;
        if (url.isNotEmpty) {
          final uri = Uri.tryParse(url);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        }
      },
    );

    // Keep the standard WebView geolocation bridge as fallback
    if (!kIsWeb) {
      final platform = _controller.platform;
      if (platform is AndroidWebViewController) {
        await platform.setUseWideViewPort(true);
        await _configureAndroidGeolocation(platform);
      }
    }

    // Pre-request native location permission so it's ready.
    // ⚠️ Do NOT await this — on some devices the permission/service check can
    // hang or throw when location is OFF, which previously meant loadRequest()
    // never ran and the page was stuck on the loader forever. Fire it off
    // independently so the WebView always loads.
    unawaited(_ensureLocationPermission());

    // Load the page regardless of location state.
    try {
      await _controller.loadRequest(
        Uri.parse(AroundYouChatWebViewScreen._chatUrl),
      );
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }

    // Safety watchdog: never let the loader stick forever (e.g. if a page
    // event is missed on some WebView implementations).
    _startLoaderWatchdog();
  }

  void _startLoaderWatchdog() {
    _loaderWatchdog?.cancel();
    _loaderWatchdog = Timer(const Duration(seconds: 20), () {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    });
  }

  /// Called when JS posts "getLocation" via AppBridge.
  Future<void> _handleGetLocationRequest() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _locationWasDisabled = true;
        await _controller.runJavaScript(
          'window.receiveLocationError("Location permission denied. Please enable location in your device settings.");',
        );
        return;
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _locationWasDisabled = true;
        await _controller.runJavaScript(
          'window.receiveLocationError("Location/GPS is turned off. Please enable it in your device settings.");',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      await _controller.runJavaScript(
        'window.receiveLocation(${position.latitude.asApiCoordinate}, '
        '${position.longitude.asApiCoordinate});',
      );
    } catch (e) {
      await _controller.runJavaScript(
        'window.receiveLocationError("Could not get location: ${e.toString().replaceAll('"', '\\"').replaceAll("'", "\\'")}");',
      );
    }
  }

  /// Pre-request native location permission on app start.
  ///
  /// Wrapped in try/catch and never awaited by the WebView load, so a hanging
  /// or throwing permission/service check (common when location is OFF on some
  /// devices) can't block the page from loading.
  Future<void> _ensureLocationPermission() async {
    if (kIsWeb) return;

    try {
      var status = await Permission.locationWhenInUse.status;

      if (status.isDenied) {
        status = await Permission.locationWhenInUse.request();
      }

      if (status.isPermanentlyDenied || status.isDenied) {
        _locationWasDisabled = true;
      }

      final serviceEnabled =
          await Permission.locationWhenInUse.serviceStatus.isEnabled;
      if (!serviceEnabled) {
        _locationWasDisabled = true;
      }
    } catch (_) {
      _locationWasDisabled = true;
    }
  }

  /// Android Geolocation Permission Bridge
  Future<void> _configureAndroidGeolocation(
    AndroidWebViewController platform,
  ) async {
    await platform.setGeolocationEnabled(true);

    await platform.setGeolocationPermissionsPromptCallbacks(
      onShowPrompt: (request) async {
        final serviceEnabled =
            await Permission.locationWhenInUse.serviceStatus.isEnabled;

        var status = await Permission.locationWhenInUse.status;

        if (status.isDenied) {
          status = await Permission.locationWhenInUse.request();
        }

        final granted = status.isGranted && serviceEnabled;

        if (!granted) {
          _locationWasDisabled = true;
        }

        return GeolocationPermissionsResponse(allow: granted, retain: granted);
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAndReloadIfLocationRestored();
    }
  }

  Future<void> _checkAndReloadIfLocationRestored() async {
    if (!_locationWasDisabled) return;

    final serviceEnabled =
        await Permission.locationWhenInUse.serviceStatus.isEnabled;
    final status = await Permission.locationWhenInUse.status;

    if (serviceEnabled && status.isGranted) {
      _locationWasDisabled = false;

      if (!kIsWeb) {
        final platform = _controller.platform;
        if (platform is AndroidWebViewController) {
          await _configureAndroidGeolocation(platform);
        }
      }

      await _controller.reload();
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // NAVIGATION REQUEST HANDLER (UPDATED — Google Maps fix)
  // ─────────────────────────────────────────────────────────────────────────
  Future<NavigationDecision> _handleWebViewNavigationRequest(String url) async {
    final lower = url.toLowerCase();

    // ┌─────────────────────────────────────────────────────────────────────┐
    // │ NEW: Intercept Google Maps URLs — open externally, NOT in WebView  │
    // │ This prevents: WebView hijack, state loss, reload, frozen buttons  │
    // └─────────────────────────────────────────────────────────────────────┘
    if (_isGoogleMapsUrl(lower)) {
      final uri = Uri.tryParse(url);
      if (uri != null) {
        try {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (_) {}
      }
      return NavigationDecision.prevent;
    }

    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return NavigationDecision.navigate;
    }

    if (lower.startsWith('intent:')) {
      await _launchIntentExternally(url);
      return NavigationDecision.prevent;
    }

    final uri = Uri.tryParse(url);
    if (uri == null) return NavigationDecision.prevent;

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}

    return NavigationDecision.prevent;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // NEW: Detects Google Maps URLs that must open externally
  // ─────────────────────────────────────────────────────────────────────────
  bool _isGoogleMapsUrl(String lowerUrl) {
    return lowerUrl.contains('maps.google.com') ||
        lowerUrl.contains('google.com/maps') ||
        lowerUrl.contains('maps.app.goo.gl') ||
        lowerUrl.contains('goo.gl/maps') ||
        lowerUrl.contains('google.com/maps/dir') ||
        lowerUrl.contains('google.com/maps/search') ||
        lowerUrl.startsWith('google.navigation:') ||
        lowerUrl.startsWith('geo:') ||
        lowerUrl.startsWith('comgooglemaps://');
  }

  Future<void> _launchIntentExternally(String intentUrl) async {
    final uri = Uri.tryParse(intentUrl);
    if (uri == null) return;

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  bool _isAiTabSelected(int selectedIndex, bool isUser) {
    final aiTabIndex = isUser ? 2 : 1;
    return selectedIndex == aiTabIndex;
  }

  /// Clears session data after 10 min inactivity
  Future<void> _clearChatSessionAndReload() async {
    try {
      if (mounted) setState(() => _isLoading = true);

      await _controller.clearCache();
      await _controller.clearLocalStorage();
      await WebViewCookieManager().clearCookies();

      if (!kIsWeb) {
        final platform = _controller.platform;
        if (platform is AndroidWebViewController) {
          await _configureAndroidGeolocation(platform);
        }
      }

      await _controller.loadRequest(
        Uri.parse(AroundYouChatWebViewScreen._chatUrl),
      );
    } catch (_) {}
  }

  Future<void> _onBottomNavChanged({
    required int selectedIndex,
    required bool isUser,
  }) async {
    final isAiTabSelected = _isAiTabSelected(selectedIndex, isUser);

    if (_wasAiTabSelected && !isAiTabSelected) {
      _leftAiAt = DateTime.now();
    } else if (!_wasAiTabSelected && isAiTabSelected) {
      final leftAt = _leftAiAt;
      if (leftAt != null &&
          DateTime.now().difference(leftAt) >= _clearAfterInactivity) {
        await _clearChatSessionAndReload();
      }
      _leftAiAt = null;
    }

    _wasAiTabSelected = isAiTabSelected;
  }

  @override
  void dispose() {
    _loaderWatchdog?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return BlocListener<BottomNavigationCubit, BottomNavigationState>(
      listenWhen:
          (previous, current) =>
              previous.selectedIndex != current.selectedIndex ||
              previous.isUser != current.isUser,
      listener: (context, navState) {
        unawaited(
          _onBottomNavChanged(
            selectedIndex: navState.selectedIndex,
            isUser: navState.isUser,
          ),
        );
      },
      child: Scaffold(
        backgroundColor: isDark ? Colors.black : AppColors.neutral09,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
          centerTitle: true,
          title: Text(
            'Around You AI',
            style: CustomTextStyle.heading3M(
              color: isDark ? AppColors.neutral09 : AppColors.neutral01,
            ),
          ),
        ),
        body: SafeArea(
          // Bottom inset only: keeps anything pinned to the bottom - a Continue
          // button, an input bar, a sign-in link - clear of the system navigation
          // bar. top is false because the top inset is already handled.
          top: false,
          child: Stack(
            children: [
              WebViewWidget(controller: _controller),
              if (_isLoading)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppColors.primary01),
                      16.toVerticalSizedBox,
                      Text(
                        'Loading...',
                        style: CustomTextStyle.body2R(
                          color:
                              isDark
                                  ? AppColors.neutral05
                                  : AppColors.neutral04,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// SETUP INSTRUCTIONS FOR FLUTTER TEAM
// ===========================================================================
//
// 1. ANDROID: android/app/src/main/AndroidManifest.xml
//    Add inside <manifest> tag, BEFORE <application>:
//
//    <queries>
//        <intent>
//            <action android:name="android.intent.action.VIEW" />
//            <data android:scheme="google.navigation" />
//        </intent>
//        <intent>
//            <action android:name="android.intent.action.VIEW" />
//            <data android:scheme="geo" />
//        </intent>
//        <intent>
//            <action android:name="android.intent.action.VIEW" />
//            <data android:scheme="https" />
//        </intent>
//    </queries>
//
// 2. iOS: ios/Runner/Info.plist
//    Add inside <dict>:
//
//    <key>LSApplicationQueriesSchemes</key>
//    <array>
//        <string>comgooglemaps</string>
//        <string>google.navigation</string>
//    </array>
//
// 3. No new packages needed — url_launcher is already in the project.
//
// ===========================================================================
// WHAT THIS FIX DOES:
// ===========================================================================
//
// BEFORE: User taps Directions/Google → maps.google.com loads INSIDE WebView
//         → AI chat replaced → state lost → buttons freeze → user stuck
//
// AFTER:  User taps Directions/Google → native Google Maps app opens externally
//         → user navigates → presses Back → returns to AI chat (preserved)
//
// HOW IT WORKS:
//   1. _isGoogleMapsUrl() detects all Google Maps URL patterns
//   2. _handleWebViewNavigationRequest() checks BEFORE allowing navigation
//   3. If it's a maps URL → launchUrl(externally) + prevent WebView navigation
//   4. MapsHandler JS channel provides an explicit bridge for script_ai.js
//   5. WebView stays alive, AI chat preserved, no reload
//
// ===========================================================================

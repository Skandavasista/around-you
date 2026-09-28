import 'package:around_you/constants/constants.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/utils/storage_utils.dart';

/// Decides whether the permission disclosure still has to be shown.
///
/// Lives on its own because post-login navigation is not funnelled through a
/// single place: `checkIfUserLoggedIn` handles most of it, but Google sign-in
/// jumps straight to the bottom navigation for a returning user, and straight
/// to the onboarding start for a brand-new one. Gating only inside
/// `checkIfUserLoggedIn` therefore missed exactly the case that matters most —
/// signing in with an account that already exists.
abstract class PermissionDisclosureGate {
  /// Sends the user to the disclosure if they have not answered it yet.
  ///
  /// Returns true when it took over navigation, so the caller must return
  /// instead of navigating somewhere else. The disclosure hands control back by
  /// calling `checkIfUserLoggedIn`, which then routes to wherever this call
  /// would have gone.
  static Future<bool> routeIfNeeded() async {
    final answered = await SecureStorage.instance.readBool(
      AppStrings.permissionDisclosureShown,
    );
    if (answered) return false;
    AppRoutes.appRouter.go(Routes.permissionDisclosure);
    return true;
  }
}

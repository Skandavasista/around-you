import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Around You drawer with light and dark theme support.
class CustomDrawer extends StatelessWidget {
  const CustomDrawer({super.key});

  static const _green = Color(0xFF32B526);

  void _navigate(BuildContext context, String route) {
    Navigator.of(context).pop();
    AppRoutes.appRouter.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? const Color(0xFF080808) : Colors.white;
    final tile = isDark ? const Color(0xFF1D1D1F) : const Color(0xFFF4F4F4);
    final foreground = isDark ? Colors.white : const Color(0xFF161616);
    final muted = isDark ? const Color(0xFFA7A7AA) : const Color(0xFF666666);
    final divider = isDark ? const Color(0xFF28282A) : const Color(0xFFE5E5E5);
    return Drawer(
      width: MediaQuery.sizeOf(context).width * 0.78,
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 18),
              child: Row(
                children: [
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: 'Around ', style: TextStyle(color: foreground)),
                      const TextSpan(text: 'You', style: TextStyle(color: _green)),
                    ]),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  Material(
                    color: tile,
                    shape: const CircleBorder(),
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Close menu',
                      icon: Icon(Icons.close, color: foreground, size: 19),
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ),
            BlocBuilder<HomeCubit, HomeState>(
              builder: (context, state) {
                if (state.userType != UserType.user) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Material(
                    color: tile,
                    borderRadius: BorderRadius.circular(13),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _navigate(context, Routes.leaderBoard),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
                        child: Row(children: [
                          Icon(Icons.emoji_events_outlined, color: isDark ? const Color(0xFFFFCE32) : const Color(0xFF997000), size: 21),
                          const SizedBox(width: 14),
                          Expanded(child: Text('Public Leaderboard', style: TextStyle(color: foreground, fontWeight: FontWeight.w700, fontSize: 14))),
                          Icon(Icons.chevron_right, color: muted, size: 20),
                        ]),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Divider(color: divider, height: 1),
            ),
            const SizedBox(height: 22),
            BlocBuilder<HomeCubit, HomeState>(
              builder: (context, state) {
                if (state.userType != UserType.user) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionLabel('ACTIVITY'),
                    const SizedBox(height: 8),
                    _DrawerAction(
                      icon: Icons.history,
                      label: 'My Activity',
                      onTap: () => _navigate(context, Routes.myActivities),
                    ),
                    const SizedBox(height: 18),
                  ],
                );
              },
            ),
            const _SectionLabel('SETTINGS'),
            const SizedBox(height: 8),
            _DrawerAction(
              icon: Icons.settings_outlined,
              label: 'Your Settings',
              onTap: () => _navigate(context, Routes.settings),
            ),
            _DrawerAction(
              icon: Icons.dark_mode_outlined,
              label: 'Dark Mode',
              trailing: Switch.adaptive(
                value: isDark,
                activeColor: _green,
                onChanged: (value) {
                  if (value) {
                    AdaptiveTheme.of(context).setDark();
                  } else {
                    AdaptiveTheme.of(context).setLight();
                  }
                },
              ),
              onTap: () {
                if (isDark) {
                  AdaptiveTheme.of(context).setLight();
                } else {
                  AdaptiveTheme.of(context).setDark();
                }
              },
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
              child: Material(
                color: tile,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.read<UserCubit>().logOut(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                    child: Row(children: [
                      const Icon(Icons.logout_rounded, color: _green, size: 20),
                      const SizedBox(width: 14),
                      Expanded(child: Text('Log out', style: TextStyle(color: foreground, fontSize: 14, fontWeight: FontWeight.w600))),
                      Icon(Icons.chevron_right, color: muted, size: 19),
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Text(label, style: TextStyle(color: isDark ? const Color(0xFF96969B) : const Color(0xFF666666), fontSize: 11, fontWeight: FontWeight.w500)),
    );
  }
}

class _DrawerAction extends StatelessWidget {
  const _DrawerAction({required this.icon, required this.label, required this.onTap, this.trailing});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      minLeadingWidth: 24,
      dense: true,
      leading: Icon(icon, color: isDark ? const Color(0xFFD8D8DC) : const Color(0xFF444444), size: 21),
      title: Text(label, style: TextStyle(color: isDark ? Colors.white : const Color(0xFF161616), fontSize: 14, fontWeight: FontWeight.w500)),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

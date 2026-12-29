import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/profile/screen/profile.dart' show ProfileParms;
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExplorePage {
  final String? userProfile;
  final String? userName;
  final String? fullName;
  final String? userType;
  final String? id;
  ExplorePage({
    this.fullName,
    this.userName,
    this.userProfile,
    this.userType,
    this.id,
  });
}

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final ScrollController _scrollController = ScrollController();
  late final HomeCubit _home;
  int _filter = 0;
  bool _openingProfile = false;

  @override
  void initState() {
    super.initState();
    _home = context.read<HomeCubit>();
    _home.clearExploreSearch();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _home.cancelExploreSearch();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final p = _scrollController.position;
    if (p.maxScrollExtent > 0 && p.pixels >= p.maxScrollExtent - 240) {
      _home.onSearch(isLoadMore: true);
    }
  }

  Future<void> _open(ExplorePage item, String query) async {
    final state = _home.state;
    final id = item.id?.trim() ?? '';
    final type = item.userType?.trim().toLowerCase();
    if (_openingProfile || id.isEmpty ||
        state.exploreApiStatus != ApiStatus.success ||
        state.searchQuery != query || state.searchController.text.trim() != query ||
        !state.exploreResult.any((e) => e.id == item.id && e.userType == item.userType) ||
        (type != 'user' && type != 'organization')) return;
    _openingProfile = true;
    FocusScope.of(context).unfocus();
    try {
      await AppRoutes.appRouter.push(Routes.profile,
        extra: type == 'user'
          ? ProfileParms(userId: id, myProfile: false)
          : ProfileParms(organizationId: id, myProfile: false));
    } finally {
      _openingProfile = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDarkMode;
    final bg = dark ? const Color(0xFF080808) : Colors.white;
    final surface = dark ? const Color(0xFF171717) : const Color(0xFFF5F6F5);
    final ink = dark ? Colors.white : const Color(0xFF171717);
    final muted = dark ? const Color(0xFFA0A0A0) : const Color(0xFF666666);
    final border = dark ? const Color(0xFF303030) : const Color(0xFFE2E5E2);
    final green = AppColors.primary01;
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(backgroundColor: bg, foregroundColor: ink,
        elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
        title: const Text('Search', style: TextStyle(fontWeight: FontWeight.w700))),
      body: SafeArea(top: false, child: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          final query = state.searchController.text.trim();
          final current = state.searchQuery == query;
          final loading = query.isNotEmpty && (!current || state.exploreApiStatus == ApiStatus.loading);
          final failed = current && state.exploreApiStatus == ApiStatus.failed;
          final results = current && !loading && !failed && query.isNotEmpty
            ? state.exploreResult.where((e) {
                final type = e.userType?.trim().toLowerCase();
                return (e.id?.trim().isNotEmpty ?? false) &&
                    (type == 'user' || type == 'organization') &&
                    (_filter == 0 || (_filter == 1 && type == 'user') ||
                    (_filter == 2 && type == 'organization'));
              }).toList() : <ExplorePage>[];
          return Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TextField(
                controller: state.searchController,
                textInputAction: TextInputAction.search,
                style: TextStyle(color: ink, fontSize: 15),
                onChanged: (_) { _home.onSearchChanged(); },
                onSubmitted: (_) => _home.onSearch(),
                decoration: InputDecoration(
                  filled: true, fillColor: surface,
                  hintText: 'Search people or organizations',
                  hintStyle: TextStyle(color: muted, fontSize: 14),
                  prefixIcon: Icon(Icons.search_rounded, color: green),
                  suffixIcon: query.isEmpty ? null : IconButton(
                    tooltip: 'Clear search', icon: Icon(Icons.close_rounded, color: muted),
                    onPressed: _home.clearExploreSearch),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: border)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: green)),
                ),
              )),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: List.generate(3, (i) => Expanded(
                flex: i == 2 ? 2 : 1,
                child: Padding(padding: EdgeInsets.only(right: i == 2 ? 0 : 8),
                  child: ChoiceChip(
                    label: SizedBox(width: double.infinity, child: Text(
                      ['All', 'People', 'Organizations'][i], textAlign: TextAlign.center,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: _filter == i ? Colors.white : ink))),
                    selected: _filter == i, showCheckmark: false,
                    selectedColor: green, backgroundColor: surface,
                    side: BorderSide(color: _filter == i ? green : border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    onSelected: (_) {
                      setState(() => _filter = i);
                      if (_scrollController.hasClients) _scrollController.jumpTo(0);
                    },
                  ))))),
            ),
            const SizedBox(height: 10),
            if (query.isEmpty) _AskAroundYouAiCard(isDark: dark),
            Expanded(child: loading
              ? ListView.builder(padding: const EdgeInsets.all(16), itemCount: 5,
                  itemBuilder: (_, __) => Container(height: 72, margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [CircleAvatar(radius: 22, backgroundColor: border), const SizedBox(width: 12),
                      Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start,
                        children: [Container(height: 10, width: 130, color: border), const SizedBox(height: 9), Container(height: 8, width: 88, color: border)]))])))
              : failed ? _message(Icons.error_outline, 'Search unavailable', 'Please try again.', ink, muted,
                  action: TextButton(onPressed: () => _home.onSearch(), child: const Text('Retry')))
              : results.isEmpty ? _message(Icons.person_search_outlined,
                  query.isEmpty ? 'Find people and organizations' : 'No matching results',
                  query.isEmpty ? 'Enter a name or username to get started.' : 'Try another name or category.', ink, muted,
                  action: query.isNotEmpty && state.searchHasMore ? TextButton(
                    onPressed: state.searchLoadingMore ? null : () => _home.onSearch(isLoadMore: true),
                    child: Text(state.searchLoadingMore ? 'Loading...' : 'Load more results')) : null)
              : ListView.builder(controller: _scrollController,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: results.length + 2,
                  itemBuilder: (context, index) {
                    if (index == 0) return Padding(padding: const EdgeInsets.only(bottom: 12),
                      child: Text('Search results', style: TextStyle(color: muted, fontWeight: FontWeight.w600)));
                    if (index == results.length + 1) return state.searchLoadingMore
                      ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
                      : state.searchHasMore ? TextButton(onPressed: () => _home.onSearch(isLoadMore: true), child: const Text('Load more results')) : const SizedBox.shrink();
                    final item = results[index - 1];
                    final name = item.fullName?.trim() ?? '';
                    final handle = item.userName?.trim() ?? '';
                    final org = item.userType?.trim().toLowerCase() == 'organization';
                    return Padding(key: ValueKey('${item.userType}:${item.id}'), padding: const EdgeInsets.only(bottom: 8),
                      child: Material(color: surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: border)),
                        child: InkWell(borderRadius: BorderRadius.circular(14), onTap: () => _open(item, query),
                          child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
                            ClipOval(child: ImageLoader.profileAvatar(item.userProfile, width: 46, height: 46, fit: BoxFit.cover)),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(name.isEmpty ? handle : name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: ink, fontWeight: FontWeight.w600, fontSize: 15)),
                              if (handle.isNotEmpty) Text(handle.startsWith('@') ? handle : '@$handle', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12)),
                              const SizedBox(height: 4), Text(org ? 'Organization' : 'Person', style: TextStyle(color: dark ? green : const Color(0xFF247A20), fontSize: 11)),
                            ])),
                            Icon(Icons.chevron_right_rounded, color: muted),
                          ])))));
                  })),
          ]);
        },
      )),
    );
  }

  Widget _message(IconData icon, String title, String subtitle, Color ink, Color muted, {Widget? action}) {
    return Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 52, color: AppColors.primary01), const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 18)),
        const SizedBox(height: 8), Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: muted)),
        if (action != null) action,
      ])));
  }
}

/// Shortcut from Explore into Around You AI.
///
/// Explore is pushed on top of the bottom navigation, so this switches the
/// navigation's page underneath and then pops — rather than pushing a second
/// AroundYouChatWebViewScreen, which would build a second WebView and lose
/// whatever conversation the first one was holding.
class _AskAroundYouAiCard extends StatelessWidget {
  const _AskAroundYouAiCard({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16.widthMultiplier,
        0,
        16.widthMultiplier,
        12.heightMultiplier,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16.radiusMultiplier),
        onTap: () {
          context.read<BottomNavigationCubit>().goToAroundYouAi();
          AppRoutes.appRouter.pop();
        },
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 14.widthMultiplier,
            vertical: 12.heightMultiplier,
          ),
          decoration: BoxDecoration(
            color:
                isDark
                    ? AppColors.primary01.withValues(alpha: 0.12)
                    : AppColors.primary01.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16.radiusMultiplier),
            border: Border.all(
              color: AppColors.primary01.withValues(alpha: 0.5),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome,
                color: AppColors.primary01,
                size: 22.widthMultiplier,
              ),
              12.toHorizontalSizedBox,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RichText(
                      text: TextSpan(
                        text: 'Ask Around You ',
                        style: CustomTextStyle.body2SemiBold(
                          color:
                              isDark
                                  ? AppColors.neutral09
                                  : AppColors.neutral01,
                        ),
                        children: [
                          TextSpan(
                            text: 'AI',
                            style: CustomTextStyle.body2SemiBold(
                              color: AppColors.primary01,
                            ),
                          ),
                        ],
                      ),
                    ),
                    2.toVerticalSizedBox,
                    Text(
                      "Find offers, events, food and what's happening near you.",
                      style: CustomTextStyle.body4R(
                        color: AppColors.neutral05,
                      ),
                    ),
                  ],
                ),
              ),
              8.toHorizontalSizedBox,
              Icon(
                Icons.chevron_right,
                color: AppColors.neutral05,
                size: 20.widthMultiplier,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

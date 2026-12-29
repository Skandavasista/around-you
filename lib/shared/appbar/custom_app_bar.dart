import 'package:cached_network_image/cached_network_image.dart';
import 'package:around_you/shared/widgets/share_options_screen.dart';
import 'package:around_you/pages/create_post/screen/organization_compose_screen.dart';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/profile/screen/profile.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../style/constants/app_colors.dart';
import '../../style/constants/custom_text_style.dart';

class CustomAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String? title;
  final bool? showBackButton;
  final Widget? suffix;
  final double? height;
  final TabController? tabController;
  final List<String>? tabList;
  final Color? backgroundColor;
  final bool? isTraveledMode;
  final UserType? userType;
  final bool showIcon;
  final bool? showToolTip;
  final int? unreadNotificationCount;
  final bool? isNotification;
  final bool? traveModeHasNotification;
  final bool? fromHome;
  final Future<void> Function()? onOrganizationPostSaved;
  const CustomAppBar({
    super.key,
    this.title,
    this.showBackButton,
    this.suffix,
    this.height,
    this.tabController,
    this.tabList,
    this.backgroundColor,
    this.isTraveledMode,
    this.userType,
    required this.showIcon,
    this.showToolTip,
    this.unreadNotificationCount,
    this.isNotification,
    this.traveModeHasNotification,
    this.fromHome,
    this.onOrganizationPostSaved,
  });
  @override
  Size get preferredSize =>
      Size.fromHeight(height ?? AppBar().preferredSize.height);
  @override
  State<CustomAppBar> createState() => _CustomAppBarState();
}

class _CustomAppBarState extends State<CustomAppBar> {
  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final travelHeader = widget.fromHome == true && widget.isTraveledMode == true;
    return AppBar(
      foregroundColor: travelHeader ? Colors.white : null,
      iconTheme: travelHeader ? const IconThemeData(color: Colors.white) : null,
      systemOverlayStyle: travelHeader ? SystemUiOverlayStyle.light : null,
      surfaceTintColor: travelHeader ? Colors.transparent : null,
      scrolledUnderElevation: 0,
      backgroundColor:
          widget.backgroundColor ??
          (isDark ? Colors.black : AppColors.neutral09),
      toolbarHeight: widget.height ?? 56,
      centerTitle: true,
      titleSpacing: 0,
      leadingWidth: widget.fromHome == true ? 96 : null,
      leading:
          widget.fromHome == true
              ? Builder(
                builder:
                    (toolbarContext) => Row(
                      children: [
                        SizedBox(
                          width: 48,
                          child: IconButton(
                            tooltip: 'Open menu',
                            onPressed:
                                () => Scaffold.of(toolbarContext).openDrawer(),
                            icon: const Icon(Icons.menu, size: 22),
                          ),
                        ),
                        SizedBox(
                          width: 40,
                          child: IconButton(
                            tooltip: 'Share',
                            padding: EdgeInsets.zero,
                            onPressed: () async {
                              final home = context.read<HomeCubit>();
                              if (home.state.userType == UserType.organization) {
                                final org = home.state.organizationProfileModel?.profile?.firstOrNull;
                                final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => OrganizationComposeScreen(name: org?.organizationName ?? "Organization", photo: org?.profilePic)));
                                if (saved == true && mounted) {
                                  await Future.wait<void>([home.refreshCurrentFeed(), if (widget.onOrganizationPostSaved != null) widget.onOrganizationPostSaved!()]);
                                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Post saved")));
                                }
                                return;
                              }
                              final profile = context
                                  .read<HomeCubit>()
                                  .state
                                  .userProfileModel
                                  ?.profile
                                  ?.firstOrNull;
                              final username = profile?.username?.trim() ?? '';
                              final state = context.read<HomeCubit>().state;
                              final photo = state.userType == UserType.organization ? state.organizationProfileModel?.profile?.firstOrNull?.profilePic : state.userType == UserType.blogger ? state.bloggersProfileModel?.profile.firstOrNull?.profilePic : state.userProfileModel?.profile?.firstOrNull?.profilePic;

                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ShareOptionsScreen(
                                    username: username,
                                    profileImageUrl: photo,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.add,
                              color: Color(0xFF32B526),
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
              )
              : widget.showBackButton == true && context.canPop()
              ? AppClickable(
                onPressed: AppRoutes.appRouter.pop,
                child: const Icon(Icons.arrow_back, size: 24),
              )
              : null,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: RichText(
              text: TextSpan(
                text: '${LocaleKeys.around.tr().trim()}\u00A0',
                style: CustomTextStyle.outfitBold().copyWith(
                  color:
                      widget.isTraveledMode == true
                          ? AppColors.neutral09
                          : isDark
                          ? AppColors.neutral09
                          : AppColors.neutral10,
                  fontSize: 16.textMultiplier,
                  fontWeight: FontWeight.w800,
                ),
                children: [
                  TextSpan(
                    text: LocaleKeys.you.tr().trim(),
                    style: CustomTextStyle.outfitBold().copyWith(
                      color: const Color(0xFF32B526),
                      fontSize: 16.textMultiplier,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.fromHome == true) ...[
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  text: 'Discover. Share. Explore ',
                  children: [
                    TextSpan(
                      text: 'Locally.',
                      style: TextStyle(
                        color: (travelHeader || isDark)
                            ? const Color(0xFF32B526)
                            : const Color(0xFF237A20),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.15,
                  color: (travelHeader || isDark)
                      ? Colors.white70
                      : const Color(0xFF505050),
                ),
              ),
            ),
          ],
        ],
      ),
      actions:
          widget.showIcon
              ? [
                if (widget.userType == UserType.user)
                  GestureDetector(
                    onTap: () {
                      AppRoutes.appRouter.push(Routes.explore);
                    },
                    // Same 8px inset the notification icon already
                    // carries, so both occupy a 32px box and their
                    // centres sit an equal distance apart. Deliberately
                    // the identical literal rather than a multiplier —
                    // matching the neighbour is what keeps the spacing
                    // even. It also gives search a proper tap target
                    // instead of a bare 16px glyph.
                    child: Padding(
                      padding: const EdgeInsets.all(6.0),
                      child: ImageLoader.assetSvg(
                        ImagePath.search,
                        color:
                            (travelHeader || isDark) ? AppColors.neutral09 : AppColors.neutral01,
                        width: 18.widthMultiplier,
                        height: 18.heightMultiplier,
                      ),
                    ),
                  ),
                if (widget.traveModeHasNotification ?? false)
                  GestureDetector(
                    onTap: () {
                      AppRoutes.appRouter.push(Routes.notification);
                    },
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(6.0),
                          child: ImageLoader.assetSvg(
                            ImagePath.notification,
                            color:
                                (travelHeader || isDark)
                                    ? AppColors.neutral09
                                    : AppColors.neutral01,
                            width: 18.widthMultiplier,
                            height: 18.heightMultiplier,
                          ),
                        ),
                        if ((widget.unreadNotificationCount ?? 0) > 0)
                          Positioned(
                            top: 5.widthMultiplier,
                            right: 6.widthMultiplier,

                            child: Container(
                              padding: EdgeInsets.all(4.widthMultiplier),
                              decoration: BoxDecoration(
                                color: Color(0XFF32b526),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                // Give the search and bell a little more room before
                // the larger profile avatar. The smaller trailing inset
                // below keeps the avatar in its original position.
                const SizedBox(width: 4),
                // No loose spacer here: search and notification each
                // carry their own 8px inset, so this extra 8 only
                // applied to the profile side and made that gap twice
                // the other one.
                BlocBuilder<HomeCubit, HomeState>(
                  buildWhen: (previous, current) =>
                      previous.userProfileModel != current.userProfileModel ||
                      previous.organizationProfileModel != current.organizationProfileModel ||
                      previous.bloggersProfileModel != current.bloggersProfileModel,
                  builder: (context, state) {
                    final profile =
                        state.userProfileModel?.profile?.firstOrNull;
                    final photoUrl = (widget.userType == UserType.organization
                            ? state.organizationProfileModel?.profile?.firstOrNull?.profilePic
                            : widget.userType == UserType.blogger
                                ? state.bloggersProfileModel?.profile.firstOrNull?.profilePic
                                : profile?.profilePic)?.trim() ?? '';
                    final uri = Uri.tryParse(photoUrl);
                    final hasPhoto = uri != null &&
                        (uri.scheme == 'https' || uri.scheme == 'http') &&
                        uri.host.isNotEmpty;
                    Widget logo() => ImageLoader.asset(
                      ImagePath.logo,
                      width: 36,
                      height: 36,
                      fit: BoxFit.contain,
                    );

                    return GestureDetector(
                      onTap: () {
                        if (widget.userType == UserType.user) {
                          AppRoutes.appRouter.push(
                            Routes.profile,
                            extra: ProfileParms(
                              myProfile: true,
                              userId: profile?.userId,
                            ),
                          );
                        }
                      },
                      child: SizedBox(
                        width: 40,
                        height: 44,
                        child: Center(
                          child: Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFF242424),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white24,
                                width: 1,
                              ),
                            ),
                            child: ClipOval(
                              child: SizedBox(
                                width: 36,
                                height: 36,
                                child: hasPhoto
                                    ? CachedNetworkImage(
                                        key: ValueKey(photoUrl),
                                        imageUrl: photoUrl,
                                        fit: BoxFit.cover,
                                        memCacheWidth: (36 * MediaQuery.devicePixelRatioOf(context)).ceil(),
                                        fadeInDuration: Duration.zero,
                                        fadeOutDuration: Duration.zero,
                                        placeholderFadeInDuration: Duration.zero,
                                        placeholder: (_, __) => logo(),
                                        errorWidget: (_, __, ___) => logo(),
                                      )
                                    : logo(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
              ]
              : widget.isNotification ?? false
              ? [SizedBox(width: 40)]
              : [],
    );
  }

  @override
  Size get preferredSize {
    if (widget.height != null) {
      return Size(double.maxFinite, widget.height!);
    }
    return AppBar().preferredSize;
  }
}

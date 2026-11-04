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
    return PreferredSize(
      preferredSize: Size.zero,
      child: Container(
        color:
            widget.backgroundColor ??
            (isDark ? AppColors.neutral10 : AppColors.neutral09),
        child: Column(
          children: [
            AppBar(
              scrolledUnderElevation: 0,

              backgroundColor:
                  widget.backgroundColor ??
                  (isDark ? const Color(0xFF080808) : AppColors.neutral09),
              toolbarHeight: widget.height ?? 56,

              // Home: left-align + / bulb so they sit near the drawer; logo stays
              // visually centered via Expanded. Other screens keep a centered title.
              centerTitle: widget.fromHome != true,
              titleSpacing: widget.fromHome == true ? 0 : 0,
              leading:
                  widget.showBackButton == true && context.canPop()
                      ? AppClickable(
                        onPressed: AppRoutes.appRouter.pop,
                        child: const Icon(Icons.arrow_back, size: 24),
                      )
                      : null,
              title: SizedBox(
                width: double.infinity,
                child:
                    widget.fromHome == true
                        ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 32,
                              height: 40,
                              child: AppClickable(
                                onPressed: () {
                                  AppRoutes.appRouter.push(Routes.createPost);
                                },
                                child: Center(
                                  child: Icon(
                                    Icons.add,
                                    size: 24,
                                    color: widget.isTraveledMode == true
                                        ? AppColors.neutral09
                                        : const Color(0xFF32B526),
                                  ),
                                ),
                              ),
                            ),
                            if (widget.showToolTip ?? false) ...[
                              const SizedBox(width: 2),
                              Tooltip(
                                showDuration: Duration(seconds: 3),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16.widthMultiplier,
                                  vertical: 8.heightMultiplier,
                                ),
                                triggerMode: TooltipTriggerMode.tap,
                                message:
                                    "Coming soon: Smart Suggestions around you!",
                                child: SizedBox(
                                  width: 30,
                                  height: 40,
                                  child: Center(
                                    child: ImageLoader.asset(
                                      widget.isTraveledMode == true
                                          ? ImagePath.idea2
                                          : ImagePath.idea,
                                      color: widget.isTraveledMode == true
                                          ? AppColors.neutral09
                                          : const Color(0xFF32B526),
                                      height: 21,
                                      width: 21,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                            ],
                            Expanded(
                              child: Center(
                                child: RichText(
                                  text: TextSpan(
                                    text: LocaleKeys.around.tr(),
                                    style: CustomTextStyle.outfitBold()
                                        .copyWith(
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
                                        text: ' ${LocaleKeys.you.tr()}',
                                        style: CustomTextStyle.outfitBold()
                                            .copyWith(
                                              color:
                                                  widget.isTraveledMode == true
                                                      ? Color(0XFF05B125)
                                                      : Color(0XFF32b526),
                                              fontSize: 16.textMultiplier,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                        : Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment:
                                widget.showToolTip ?? false
                                    ? MainAxisAlignment.start
                                    : MainAxisAlignment.center,
                            children: [
                              if (widget.showToolTip ?? false) ...[
                                Tooltip(
                                  showDuration: Duration(seconds: 3),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16.widthMultiplier,
                                    vertical: 8.heightMultiplier,
                                  ),
                                  triggerMode: TooltipTriggerMode.tap,
                                  message:
                                      "Coming soon: Smart Suggestions around you!",
                                  child: ImageLoader.asset(
                                    widget.isTraveledMode == true
                                        ? ImagePath.idea2
                                        : ImagePath.idea,
                                    color:
                                        widget.isTraveledMode == true
                                            ? AppColors.neutral09
                                            : Color(0XFF32b526),
                                    height: 24.heightMultiplier,
                                    width: 24.widthMultiplier,
                                  ),
                                ),
                                16.toHorizontalSizedBox,
                              ],
                              RichText(
                                text: TextSpan(
                                  text: LocaleKeys.around.tr(),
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
                                      text: ' ${LocaleKeys.you.tr()}',
                                      style: CustomTextStyle.outfitBold()
                                          .copyWith(
                                            color:
                                                widget.isTraveledMode == true
                                                    ? Color(0XFF05B125)
                                                    : Color(0XFF32b526),
                                            fontSize: 16.textMultiplier,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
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
                                    isDark
                                        ? AppColors.neutral09
                                        : AppColors.neutral01,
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
                                        isDark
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
                                      padding: EdgeInsets.all(
                                        4.widthMultiplier,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Color(0XFF32b526),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        // No loose spacer here: search and notification each
                        // carry their own 8px inset, so this extra 8 only
                        // applied to the profile side and made that gap twice
                        // the other one.
                        BlocBuilder<HomeCubit, HomeState>(
                          builder: (context, state) {
                            if (state
                                        .userProfileModel
                                        ?.profile
                                        ?.firstOrNull
                                        ?.profilePic
                                        ?.isNotEmpty ==
                                    true ||
                                state
                                        .organizationProfileModel
                                        ?.profile
                                        ?.firstOrNull
                                        ?.profilePic
                                        ?.isNotEmpty ==
                                    true ||
                                state
                                        .bloggersProfileModel
                                        ?.profile
                                        .firstOrNull
                                        ?.profilePic
                                        ?.isNotEmpty ==
                                    true) {
                              return GestureDetector(
                                onTap: () {
                                  if (widget.userType == UserType.user) {
                                    AppRoutes.appRouter.push(
                                      Routes.profile,
                                      extra: ProfileParms(
                                        userId:
                                            state
                                                .userProfileModel
                                                ?.profile
                                                ?.firstOrNull
                                                ?.userId ??
                                            '',
                                        organizationId:
                                            state
                                                .organizationProfileModel
                                                ?.profile
                                                ?.firstOrNull
                                                ?.organizationId ??
                                            '',
                                        bloggerId:
                                            state
                                                .bloggersProfileModel
                                                ?.profile
                                                .firstOrNull
                                                ?.bloggerId ??
                                            '',
                                        myProfile: true,
                                      ),
                                    );
                                  }
                                },
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    50.radiusMultiplier,
                                  ),
                                  child: ImageLoader.cachedNetworkImage(
                                    state
                                            .userProfileModel
                                            ?.profile
                                            ?.firstOrNull
                                            ?.profilePic ??
                                        state
                                            .organizationProfileModel
                                            ?.profile
                                            ?.firstOrNull
                                            ?.profilePic ??
                                        state
                                            .bloggersProfileModel
                                            ?.profile
                                            .firstOrNull
                                            ?.profilePic ??
                                        '',
                                    width: 32.widthMultiplier,
                                    height: 32.heightMultiplier,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              );
                            }
                            return GestureDetector(
                              onTap: () {
                                if (widget.userType == UserType.user) {
                                  AppRoutes.appRouter.push(
                                    Routes.profile,
                                    extra: ProfileParms(
                                      myProfile: true,
                                      userId:
                                          state
                                              .userProfileModel
                                              ?.profile
                                              ?.firstOrNull
                                              ?.userId,
                                    ),
                                  );
                                }
                              },
                              child: ImageLoader.asset(
                                ImagePath.logo,
                                width: 40.widthMultiplier,
                              ),
                            );
                          },
                        ),
                        12.toHorizontalSizedBox,
                      ]
                      : widget.isNotification ?? false
                      ? [SizedBox(width: 40)]
                      : [],
            ),
          ],
        ),
      ),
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

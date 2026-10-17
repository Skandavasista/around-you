import 'package:around_you/constants/image_path.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileUpperCard extends StatelessWidget {
  final bool myProfile;

  /// True when viewing a user profile (userId was passed).
  final bool isUserPost;

  /// True when viewing a blogger profile (bloggerId was passed).
  final bool isBloggerProfile;

  /// True when viewing an organization profile (organizationId was passed).
  final bool isOrganizationProfile;
  const ProfileUpperCard({
    super.key,
    required this.myProfile,
    required this.isUserPost,
    this.isBloggerProfile = false,
    this.isOrganizationProfile = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        // Use only the profile source for the type we're viewing (avoids showing
        // another profile's data when switching user → blogger → org).
        final profilePic =
            isUserPost
                ? (state.userProfile.firstOrNull?.profilePic ?? '')
                : isBloggerProfile
                ? (state
                        .bloggerProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.profilePic ??
                    '')
                : (state
                        .organizationProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.profilePic ??
                    '');
        final fullName =
            isUserPost
                ? (state.userProfile.firstOrNull?.fullName ?? '')
                : isBloggerProfile
                ? (state
                        .bloggerProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.bloggerName ??
                    '')
                : (state
                        .organizationProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.organizationName ??
                    '');
        final handle =
            isUserPost
                ? (state.userProfile.firstOrNull?.username ?? '')
                : isBloggerProfile
                ? (state
                        .bloggerProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.bloggerHandle ??
                    '')
                : (state
                        .organizationProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.organizationHandle ??
                    '');
        // This stat means two different things depending on whose profile it
        // is: on your own it's how many bloggers you follow; on a blogger's
        // it's how many people follow them. It was hardcoded to 0 for every
        // non-user profile and always labelled "Following", so a blogger's
        // real follower count from the API was never shown.
        final showsFollowers = !isUserPost && isBloggerProfile;
        final followLabel = showsFollowers ? "Followers" : "Following";
        final followingCount =
            isUserPost
                ? (state.userProfile.firstOrNull?.myFollowedBloggers ?? 0)
                : showsFollowers
                ? (state
                        .bloggerProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.followers ??
                    0)
                : 0;
        final postsCount =
            isUserPost
                ? (state.userProfile.firstOrNull?.numberOfPosts ?? 0)
                : isBloggerProfile
                ? (state
                        .bloggerProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.totalPosts ??
                    0)
                : (state
                        .organizationProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.totalPosts ??
                    0);

        const companyListIndex = [
          'Shopping and Lifestyle',
          'Food and Beverage',
          'Health and Beauty',
          'Home and Livings',
          'Education and Training',
          'Real Estate and PG',
          'Automotive',
          'Technology and IT',
          'Travel and Tourism',
          'Sports and Outdoor',
          'Arts and Entertainment',
          'Pet Care and Animal Care',
          'Non - Profit and Community',
          'Events and Exhibitions',
          'Fitness and Recreation',
          'Others',
        ];
        final typeLabel =
            isUserPost
                ? 'User'
                : isBloggerProfile
                ? 'Blogger'
                : (state
                            .organizationProfileModel
                            ?.profile
                            ?.firstOrNull
                            ?.organizationType !=
                        null
                    ? companyListIndex[((state
                                    .organizationProfileModel
                                    ?.profile
                                    ?.firstOrNull
                                    ?.organizationType ??
                                1) -
                            1)
                        .clamp(0, companyListIndex.length - 1)]
                    : '');
        final email =
            isUserPost
                ? ''
                : isBloggerProfile
                ? (state
                        .bloggerProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.bloggerMail ??
                    '')
                : (state
                        .organizationProfileModel
                        ?.profile
                        ?.firstOrNull
                        ?.emailAddress ??
                    '');

        return Padding(
          padding: EdgeInsets.all(16.widthMultiplier),
          child: Row(
            // Centre, not start. The avatar is 70px tall while the text and
            // counters beside it are shorter, so top-aligning left a block of
            // dead space under them and made the three parts read as separate
            // stacked things rather than one row.
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(95.radiusMultiplier),
                    child: ImageLoader.cachedNetworkImage(
                      profilePic,
                      width: 70.widthMultiplier,
                      height: 70.widthMultiplier,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
              ),
              12.toHorizontalSizedBox,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Row(
                      // Counters sit level with the name instead of pinned to
                      // the top of it.
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    fullName,
                                    style: CustomTextStyle.body2B(),
                                  ),
                                  if (state
                                          .organizationProfileModel
                                          ?.profile
                                          ?.firstOrNull
                                          ?.orgIsVerified ==
                                      true) ...[
                                    ImageLoader.asset(
                                      ImagePath.approved,
                                      width: 14.widthMultiplier,
                                      height: 14.widthMultiplier,
                                    ),
                                  ],
                                ],
                              ),

                              6.toVerticalSizedBox,
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6.widthMultiplier,
                                  vertical: 2.heightMultiplier,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    width: 0.5.widthMultiplier,
                                    color:
                                        isDark
                                            ? AppColors.neutral08
                                            : AppColors.neutral05,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    8.radiusMultiplier,
                                  ),
                                ),
                                child: Text(
                                  handle,
                                  style: CustomTextStyle.body4R(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral10,
                                  ),
                                ),
                              ),

                              6.toVerticalSizedBox,
                              if (typeLabel.isNotEmpty)
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6.widthMultiplier,
                                    vertical: 2.heightMultiplier,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      width: 0.5.widthMultiplier,
                                      color:
                                          isDark
                                              ? AppColors.neutral08
                                              : AppColors.neutral05,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      8.radiusMultiplier,
                                    ),
                                  ),
                                  child: Text(
                                    typeLabel,
                                    style: CustomTextStyle.body4R(
                                      color:
                                          isDark
                                              ? AppColors.neutral09
                                              : AppColors.neutral10,
                                    ),
                                  ),
                                ),

                              if (email.isNotEmpty) ...[
                                4.toVerticalSizedBox,
                                Text(
                                  email,
                                  style: CustomTextStyle.body4R(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral10,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        8.toHorizontalSizedBox,
                        GestureDetector(
                          onTap: () {
                            if (myProfile) {
                              AppRoutes.appRouter.push(Routes.followedBlogger);
                            }
                          },
                          child: Column(
                            children: [
                              if (isOrganizationProfile == false)
                                Text(
                                  followLabel,
                                  style: CustomTextStyle.body2R(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral10,
                                  ),
                                ),
                              if (isOrganizationProfile == false)
                                Text(
                                  "$followingCount",
                                  style: CustomTextStyle.body2B(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral10,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        8.toHorizontalSizedBox,
                        Column(
                          children: [
                            Text(
                              "Posts",
                              style: CustomTextStyle.body2R(
                                color:
                                    isDark
                                        ? AppColors.neutral09
                                        : AppColors.neutral10,
                              ),
                            ),
                            Text(
                              "$postsCount",
                              style: CustomTextStyle.body2B(
                                color:
                                    isDark
                                        ? AppColors.neutral09
                                        : AppColors.neutral10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget interestWidget(String title) {
    return Container(
      margin: EdgeInsets.only(right: 4.widthMultiplier),
      padding: EdgeInsets.symmetric(
        horizontal: 8.widthMultiplier,
        vertical: 4.heightMultiplier,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8.radiusMultiplier),
        border: Border.all(
          width: 0.5.widthMultiplier,
          color: AppColors.neutral05,
        ),
      ),
      child: Text(
        title,
        style: CustomTextStyle.body4R(color: AppColors.neutral01),
      ),
    );
  }
}

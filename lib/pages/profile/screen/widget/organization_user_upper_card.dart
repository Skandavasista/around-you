import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OrganizationUserUpperCard extends StatelessWidget {
  const OrganizationUserUpperCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        return Padding(
          padding: EdgeInsets.all(16.widthMultiplier),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          100.radiusMultiplier,
                        ),
                        child: ImageLoader.cachedNetworkImage(
                          state
                                  .organizationUserProfileModel
                                  ?.profile
                                  ?.firstOrNull
                                  ?.profilePic ??
                              '',
                          width: 80.widthMultiplier,
                          height: 80.widthMultiplier,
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    state
                                            .organizationUserProfileModel
                                            ?.profile
                                            ?.firstOrNull
                                            ?.username ??
                                        '',
                                    style: CustomTextStyle.body2B(),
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
                                      state
                                              .organizationUserProfileModel
                                              ?.profile
                                              ?.firstOrNull
                                              ?.username ??
                                          '',
                                      style: CustomTextStyle.body4R(
                                        color:
                                            isDark
                                                ? AppColors.neutral09
                                                : AppColors.neutral10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            8.toHorizontalSizedBox,
                            // This card shows a USER's profile, viewed by an
                            // organization. "Following" is how many bloggers
                            // that user follows — it belongs to the person
                            // being viewed, not the account doing the viewing,
                            // so it was wrong to drop it here. The blogger's
                            // version of this card has always shown it.
                            Column(
                              children: [
                                Text(
                                  "Following",
                                  style: CustomTextStyle.body2R(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral01,
                                  ),
                                ),
                                Text(
                                  "${state.organizationUserProfileModel?.profile?.firstOrNull?.myFollowedBloggers ?? ''}",
                                  style: CustomTextStyle.body2B(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral01,
                                  ),
                                ),
                              ],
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
                                            : AppColors.neutral01,
                                  ),
                                ),
                                Text(
                                  "${state.organizationUserProfileModel?.profile?.firstOrNull?.numberOfPosts ?? ''}",
                                  style: CustomTextStyle.body2B(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral01,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        12.toVerticalSizedBox,
                      ],
                    ),
                  ),
                ],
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

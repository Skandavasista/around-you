import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BloggerProfileUpperCard extends StatelessWidget {
  const BloggerProfileUpperCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        return Padding(
          padding: EdgeInsets.all(16.widthMultiplier),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                          state.bloggerProfile.firstOrNull?.profilePic ?? '',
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
                                            .bloggerProfile
                                            .firstOrNull
                                            ?.bloggerName ??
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
                                              .bloggerProfile
                                              .firstOrNull
                                              ?.bloggerHandle ??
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
                            Column(
                              children: [
                                Text(
                                  "Followers",
                                  style: CustomTextStyle.body2R(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral10,
                                  ),
                                ),
                                Text(
                                  "${state.bloggerProfile.firstOrNull?.followers ?? ''}",
                                  style: CustomTextStyle.body2B(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral10,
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
                                            : AppColors.neutral10,
                                  ),
                                ),
                                Text(
                                  "${state.bloggerProfile.firstOrNull?.totalPosts ?? ''}",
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
                        12.toVerticalSizedBox,
                        Text(
                          state.bloggerProfile.firstOrNull?.bloggerMail ?? '',
                          style: CustomTextStyle.body3R(
                            color:
                                isDark
                                    ? AppColors.neutral09
                                    : AppColors.neutral10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              8.toVerticalSizedBox,
              Text(
                state.bloggerProfile.firstOrNull?.bloggerBio ?? '',
                style: CustomTextStyle.body3R(
                  color: isDark ? AppColors.neutral09 : AppColors.neutral10,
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

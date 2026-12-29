import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OrganizationProfileUpperCard extends StatelessWidget {
  const OrganizationProfileUpperCard({super.key});

  @override
  Widget build(BuildContext context) {
    final companyListIndex = [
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

    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        final isDark = context.isDarkMode;
        final org = state.organizationProfileModel?.profile?.firstOrNull;
        final uid = FirebaseAuth.instance.currentUser?.uid;
        final canFollow = uid != null && org?.organizationId != null &&
            uid != org?.organizationId &&
            context.watch<HomeCubit>().state.userType == UserType.user;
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
                        child: ImageLoader.profileAvatar(
                          state
                                  .organizationProfileModel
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
                                  Row(
                                    children: [
                                      Text(
                                        state
                                                .organizationProfileModel
                                                ?.profile
                                                ?.firstOrNull
                                                ?.organizationName ??
                                            '',
                                        style: CustomTextStyle.body2B(),
                                      ),
                                    ],
                                  ),

                                  6.toVerticalSizedBox,
                                  Wrap(
                                    runSpacing: 4.heightMultiplier,
                                    children: [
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
                                                  .organizationProfileModel
                                                  ?.profile
                                                  ?.firstOrNull
                                                  ?.organizationHandle ??
                                              '',
                                          style: CustomTextStyle.body4R(
                                            color:
                                                isDark
                                                    ? AppColors.neutral09
                                                    : AppColors.neutral10,
                                          ),
                                        ),
                                      ),

                                      6.toHorizontalSizedBox,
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
                                          companyListIndex[((state
                                                          .organizationProfileModel
                                                          ?.profile
                                                          ?.firstOrNull
                                                          ?.organizationType ??
                                                      1) -
                                                  1)
                                              .clamp(
                                                0,
                                                companyListIndex.length - 1,
                                              )],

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
                                ],
                              ),
                            ),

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
                                  state
                                          .organizationProfileModel
                                          ?.profile
                                          ?.firstOrNull
                                          ?.totalPosts
                                          .toString() ??
                                      '0',
                                  style: CustomTextStyle.body2B(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral01,
                                  ),
                                ),
                              ],
                            ),
                            16.toHorizontalSizedBox,
                          ],
                        ),

                        Text(
                          state
                                  .organizationProfileModel
                                  ?.profile
                                  ?.firstOrNull
                                  ?.emailAddress ??
                              '',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.neutral05,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              12.toVerticalSizedBox,
              Row(
                children: [
                  _stat('Followers', org?.followers),
                  _stat('Map opens', org?.mapsOpens),
                  _stat('Views', org?.views),
                ],
              ),
              if (canFollow) ...[
                8.toVerticalSizedBox,
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: org?.isFollowing == null || state.apiStatus != ApiStatus.success
                        ? null
                        : () => context.read<ProfileCubit>().toggleOrganizationFollowV2(),
                    child: Text(org?.isFollowing == true ? 'Following' : org?.isFollowing == false ? 'Follow' : '—'),
                  ),
                ),
              ],
              if ((state
                          .organizationProfileModel
                          ?.profile
                          ?.firstOrNull
                          ?.organizationBio ??
                      '')
                  .isNotEmpty) ...[
                8.toVerticalSizedBox,
                Text(
                  state
                          .organizationProfileModel
                          ?.profile
                          ?.firstOrNull
                          ?.organizationBio ??
                      '',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _stat(String label, int? value) => Expanded(
    child: Column(children: [
      Text(value?.toString() ?? '—', style: CustomTextStyle.body2B()),
      Text(label, style: CustomTextStyle.body4R()),
    ]),
  );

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

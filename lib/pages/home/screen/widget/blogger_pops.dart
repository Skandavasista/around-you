import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/dialog/app_dialog.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/circular_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:marquee/marquee.dart';
import 'package:url_launcher/url_launcher.dart';

class NearByBloggerPopUpModel {
  final String imagePath;
  final String placeName;
  final double lat;
  final double lng;
  final int review;
  final String name;
  final String googleDistance;
  final int totalBlogger;

  NearByBloggerPopUpModel({
    required this.imagePath,
    required this.placeName,

    required this.review,
    required this.name,
    required this.lat,
    required this.lng,
    required this.googleDistance,
    required this.totalBlogger,
  });
}

class NearByBloggerPopUp extends StatefulWidget {
  const NearByBloggerPopUp({super.key});
  static Future<void> show({required BuildContext context}) async {
    await showDialog(
      context: context,
      builder: (context) => NearByBloggerPopUp(),
    );
  }

  @override
  State<NearByBloggerPopUp> createState() => _NearByBloggerPopUpState();
}

class _NearByBloggerPopUpState extends State<NearByBloggerPopUp> {
  late final HomeCubit homeCubit;
  @override
  void initState() {
    super.initState();
    homeCubit = context.read<HomeCubit>();
    context.read<HomeCubit>().onMostBloggedSpotChanged(false);
    homeCubit.getNearByBloggerPopUp();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = context.isDarkMode;
    return AppDialog(
      hideCloseIcon: true,
      hideHider: true,
      showDivider: false,
      width: 308.widthMultiplier,
      height: 540.heightMultiplier,
      backgroundColor: isDarkMode ? AppColors.neutral01 : AppColors.neutral09,
      titleStyle: CustomTextStyle.heading4M(),

      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 12.widthMultiplier,
          vertical: 8.widthMultiplier,
        ),
        child: SizedBox(
          height: 520.heightMultiplier,
          child: BlocBuilder<HomeCubit, HomeState>(
            builder: (context, state) {
              return Column(
                children: [
                  _buildHeader(context, isDarkMode),
                  14.toVerticalSizedBox,
                  if (state.nearByBloggerApiStatus.isLoading) ...[
                    Expanded(child: Center(child: AppCircularLoader())),
                  ] else if (state.nearByBloggerPopUpModel.isEmpty) ...[
                    Expanded(
                      child: Center(
                        child: EmptyDataWidget(
                          title: "No Blogger Found nearby!",
                        ),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        physics: const BouncingScrollPhysics(),
                        itemCount: state.nearByBloggerPopUpModel.length,
                        separatorBuilder: (_, __) => 5.toVerticalSizedBox,
                        itemBuilder:
                            (context, index) => GestureDetector(
                              onTap: () {
                                openGoogleMaps(
                                  state.nearByBloggerPopUpModel[index].lat,
                                  state.nearByBloggerPopUpModel[index].lng,
                                );
                              },
                              child: mostBloggedSpot(
                                isDark: isDarkMode,
                                imagePath:
                                    state
                                        .nearByBloggerPopUpModel[index]
                                        .imagePath,
                                placeName:
                                    state
                                        .nearByBloggerPopUpModel[index]
                                        .totalBlogger,
                                index: index + 1,
                                review:
                                    state.nearByBloggerPopUpModel[index].review,
                                name:
                                    state.nearByBloggerPopUpModel[index].name
                                        .extractPlace(),
                                googleDistance:
                                    state
                                        .nearByBloggerPopUpModel[index]
                                        .googleDistance,
                              ),
                            ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 36.widthMultiplier,
            height: 36.widthMultiplier,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color:
                    isDark
                        ? AppColors.neutral05.withValues(alpha: 0.4)
                        : AppColors.neutral06,
                width: 1,
              ),
            ),
            child: Icon(
              Icons.arrow_back,
              size: 18.widthMultiplier,
              color: isDark ? AppColors.neutral09 : AppColors.neutral01,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🏆', style: TextStyle(fontSize: 18.textMultiplier)),
                  8.toHorizontalSizedBox,
                  Text(
                    "Top 10 Places",
                    style: CustomTextStyle.heading4M(
                      color: isDark ? AppColors.neutral09 : AppColors.neutral01,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              4.toVerticalSizedBox,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6.widthMultiplier,
                    height: 6.widthMultiplier,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary01,
                    ),
                  ),
                  6.toHorizontalSizedBox,
                  Text(
                    "Updated just now",
                    style: CustomTextStyle.body4R(color: AppColors.neutral05),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(width: 36.widthMultiplier),
      ],
    );
  }

  Widget mostBloggedSpot({
    required bool isDark,
    required String imagePath,
    required int placeName,
    required int index,
    required int review,
    required String name,
    required String googleDistance,
  }) {
    final rankColors = _rankColors(index);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8.widthMultiplier,
        vertical: 8.widthMultiplier,
      ),
      decoration: BoxDecoration(
        color:
            isDark
                ? AppColors.neutral02.withValues(alpha: 0.35)
                : AppColors.neutral08,
        borderRadius: BorderRadius.circular(12.radiusMultiplier),
        border: Border.all(
          color:
              isDark
                  ? AppColors.neutral05.withValues(alpha: 0.25)
                  : AppColors.neutral07,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _rankBadge(index, rankColors, isDark),
          10.toHorizontalSizedBox,
          ClipRRect(
            borderRadius: BorderRadius.circular(8.radiusMultiplier),
            child: ImageLoader.cachedNetworkImage(
              imagePath,
              width: 32.widthMultiplier,
              height: 32.widthMultiplier,
              fit: BoxFit.cover,
            ),
          ),
          12.toHorizontalSizedBox,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 20.widthMultiplier,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final textPainter = TextPainter(
                        text: TextSpan(
                          text: name,
                          style: CustomTextStyle.body3M(
                            color:
                                isDark
                                    ? AppColors.neutral09
                                    : AppColors.neutral01,
                          ).copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.textMultiplier,
                          ),
                        ),
                        maxLines: 1,
                        textDirection: TextDirection.ltr,
                      )..layout();

                      if (textPainter.width > constraints.maxWidth) {
                        return Marquee(
                          text: name,
                          velocity: 30,
                          blankSpace: 40,
                          startPadding: 10,
                          style: CustomTextStyle.body3M(
                            color:
                                isDark
                                    ? AppColors.neutral09
                                    : AppColors.neutral01,
                          ).copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.textMultiplier,
                          ),
                        );
                      }
                      return Text(
                        name,
                        style: CustomTextStyle.body2M(
                          color:
                              isDark
                                  ? AppColors.neutral09
                                  : AppColors.neutral01,
                        ).copyWith(fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      );
                    },
                  ),
                ),
                4.toVerticalSizedBox,
                Row(
                  children: [
                    Text(
                      placeName > 1
                          ? '$placeName reviews'
                          : '$placeName review',
                      style: CustomTextStyle.body4R(color: AppColors.neutral05),
                    ),
                    8.toHorizontalSizedBox,
                    Text(
                      '•',
                      style: CustomTextStyle.body4R(color: AppColors.neutral05),
                    ),
                    8.toHorizontalSizedBox,
                    ImageLoader.assetSvg(
                      ImagePath.star,
                      width: 14.widthMultiplier,
                      height: 14.widthMultiplier,
                    ),
                    4.toHorizontalSizedBox,
                    Text(
                      review.toString(),
                      style: CustomTextStyle.body4R(
                        color: AppColors.primary01,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
            ),
          ),
          8.toHorizontalSizedBox,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 18.widthMultiplier,
                color: AppColors.primary01,
              ),
              2.toVerticalSizedBox,
              Text(
                '$googleDistance Km',
                style: CustomTextStyle.body4R(
                  color: isDark ? AppColors.neutral09 : AppColors.neutral01,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rankBadge(int index, _RankColors colors, bool isDark) {
    return Container(
      width: 30.widthMultiplier,
      height: 30.widthMultiplier,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: colors.gradient,
        color: colors.gradient == null ? colors.fallback : null,
        border: Border.all(color: colors.border, width: 1.2),
      ),
      alignment: Alignment.center,
      child: Text(
        '$index',
        style: CustomTextStyle.body3M(
          color: colors.textColor,
        ).copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }

  _RankColors _rankColors(int index) {
    switch (index) {
      case 1:
        return _RankColors(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFD700), Color(0xFFB8860B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: const Color(0xFFFFD700),
          textColor: Colors.white,
        );
      case 2:
        return _RankColors(
          gradient: const LinearGradient(
            colors: [Color(0xFFD1D1D1), Color(0xFF7E7E7E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: const Color(0xFFD1D1D1),
          textColor: Colors.white,
        );
      case 3:
        return _RankColors(
          gradient: const LinearGradient(
            colors: [Color(0xFFCD7F32), Color(0xFF7A4A1F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: const Color(0xFFCD7F32),
          textColor: Colors.white,
        );
      default:
        return _RankColors(
          fallback: Colors.transparent,
          border: AppColors.primary01,
          textColor: AppColors.primary01,
        );
    }
  }

  String numberToOrdinal(int number) {
    if (number <= 0) return number.toString();

    if (number % 100 >= 11 && number % 100 <= 13) {
      return '${number}th';
    }

    switch (number % 10) {
      case 1:
        return '${number}st';
      case 2:
        return '${number}nd';
      case 3:
        return '${number}rd';
      default:
        return '${number}th';
    }
  }

  Future<void> openGoogleMaps(double lat, double lng) async {
    final String googleMapsUrl =
        "https://www.google.com/maps/search/?api=1&query=$lat,$lng";

    final Uri uri = Uri.parse(googleMapsUrl);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw 'Could not open the map.';
    }
  }
}

class _RankColors {
  final LinearGradient? gradient;
  final Color fallback;
  final Color border;
  final Color textColor;

  _RankColors({
    this.gradient,
    this.fallback = Colors.transparent,
    required this.border,
    required this.textColor,
  });
}

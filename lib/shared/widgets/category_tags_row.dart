import 'package:around_you/constants/image_path.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

/// Horizontal category chips with circular image rings (home / profile).
class CategoryTagsRow extends StatelessWidget {
  const CategoryTagsRow({
    super.key,
    required this.tags,
    required this.isDark,
    required this.selectedIndex,
    required this.onPressed,
    this.isTraveledMode = false,
    this.tagImageAssets,
  });

  final List<String> tags;
  final bool isDark;
  final int selectedIndex;
  final ValueChanged<int> onPressed;
  final bool isTraveledMode;
  final List<String>? tagImageAssets;

  static const userLabels = [
    'All',
    'Regular',
    'Emergency',
    'Lost and Found',
    'Rental',
    'Drop A Memory',
    'Local Events',
  ];

  static const bloggerLabels = [
    'All',
    'Restaurant and Hotel',
    'Fast Food and Street Food',
    'Travel',
    'Fashion and Apparel',
    'Cafe and Parlours',
    'Resorts ',
    'Pub',
  ];

  static const organizationLabels = [
    'All',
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

  static const List<String> userCategoryImages = [
    ImagePath.nearBy,
    ImagePath.regular,
    ImagePath.emergency,
    ImagePath.lostAndFound,
    ImagePath.rentals,
    ImagePath.dropAMemory,
    ImagePath.localEvent,
  ];

  static const List<String> bloggerCategoryImages = [
    ImagePath.nearBy,
    ImagePath.restaurantAndHotel,
    ImagePath.fastFoodAndStreetFood,
    ImagePath.bloggerTravel,
    ImagePath.fashionAndApparel,
    ImagePath.cafeAndParlours,
    ImagePath.resorts,
    ImagePath.pub,
  ];

  static const List<String> organizationCategoryImages = [
    ImagePath.nearBy,
    ImagePath.orgShoppingAndLifestyle,
    ImagePath.orgFoodAndBeverage,
    ImagePath.orgHealthAndBeauty,
    ImagePath.orgHomeAndLiving,
    ImagePath.orgEducationAndTraining,
    ImagePath.orgRealEstateAndPg,
    ImagePath.orgAutomotive,
    ImagePath.orgTechnologyAndIt,
    ImagePath.orgTravelAndTourism,
    ImagePath.orgSportsAndOutdoor,
    ImagePath.orgArtsAndEntertainment,
    ImagePath.orgPetCareAndAnimalCare,
    ImagePath.orgNonProfitAndCommunity,
    ImagePath.orgEventsAndExhibitions,
    ImagePath.orgFitnessAndRecreation,
    ImagePath.orgOthers,
  ];

  static const _tagRingColors = <Color>[
    Color(0xFF2E7D32),
    Color(0xFFD32F2F),
    Color(0xFFC49A2A),
    Color(0xFF7B1FA2),
    Color(0xFF388E3C),
    Color(0xFFC2185B),
    Color(0xFF1976D2),
    Color(0xFFE64A19),
    Color(0xFF00838F),
    Color(0xFF6A1B9A),
    Color(0xFFAD1457),
    Color(0xFF4E342E),
    Color(0xFF00695C),
    Color(0xFFEF6C00),
    Color(0xFF283593),
    Color(0xFF558B2F),
    Color(0xFF455A64),
  ];

  static const _tagIcons = <IconData>[
    Icons.radar,
    Icons.shopping_bag_outlined,
    Icons.restaurant_outlined,
    Icons.spa_outlined,
    Icons.home_outlined,
    Icons.school_outlined,
    Icons.apartment_outlined,
    Icons.directions_car_outlined,
    Icons.computer_outlined,
    Icons.flight_outlined,
    Icons.sports_soccer_outlined,
    Icons.palette_outlined,
    Icons.pets_outlined,
    Icons.volunteer_activism_outlined,
    Icons.celebration_outlined,
    Icons.fitness_center_outlined,
    Icons.more_horiz,
    Icons.hotel_outlined,
    Icons.fastfood_outlined,
    Icons.explore_outlined,
    Icons.checkroom_outlined,
    Icons.local_cafe_outlined,
    Icons.beach_access_outlined,
    Icons.local_bar_outlined,
    Icons.article_outlined,
    Icons.warning_amber_rounded,
    Icons.search_outlined,
    Icons.vpn_key_outlined,
    Icons.favorite_outline,
    Icons.event_outlined,
  ];

  static Color labelColor({
    required bool isSelected,
    required bool isDark,
    required bool isTraveledMode,
    required Color ringColor,
  }) {
    if (isTraveledMode) {
      return AppColors.neutral09;
    }
    if (isSelected) {
      return isDark ? AppColors.neutral09 : ringColor;
    }
    return isDark ? AppColors.neutral06 : AppColors.neutral03;
  }

  static const _chipSpacing = 12.0;
  static const _circleSize = 56.0;
  static const _labelMaxWidth = 88.0;

  /// Some category photos (e.g. the pub shot) are very dark and turn into a
  /// near-black blob inside the small circular chip. Lift their brightness /
  /// contrast so the subject is visible. Bright assets are left untouched.
  ColorFilter? _brightenFilterFor(String path) {
    const Set<String> darkAssets = {ImagePath.pub};
    if (!darkAssets.contains(path)) return null;

    const double scale = 1.35; // contrast / gain
    const double offset = 55.0; // brightness lift (0-255)
    return const ColorFilter.matrix(<double>[
      scale, 0, 0, 0, offset,
      0, scale, 0, 0, offset,
      0, 0, scale, 0, offset,
      0, 0, 0, 1, 0,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final labelStyle = CustomTextStyle.body3R(
      color: AppColors.neutral03,
    ).copyWith(fontSize: 8.textMultiplier, height: 1.2);

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: tags.length,
      padding: EdgeInsets.symmetric(horizontal: 8.widthMultiplier),
      separatorBuilder: (_, __) => SizedBox(width: _chipSpacing.widthMultiplier),
      itemBuilder: (context, index) {
        final isSelected = selectedIndex == index;
        final ringColor = _tagRingColors[index % _tagRingColors.length];
        final icon = _tagIcons[index % _tagIcons.length];
        final fillColor =
            isSelected
                ? ringColor.withValues(alpha: 0.25)
                : isDark
                ? const Color(0xFF1E1E1E)
                : const Color(0xFFF0F0F0);
        final imagePath =
            tagImageAssets != null &&
                    index < tagImageAssets!.length &&
                    tagImageAssets![index].isNotEmpty
                ? tagImageAssets![index]
                : null;
        final textColor = labelColor(
          isSelected: isSelected,
          isDark: isDark,
          isTraveledMode: isTraveledMode,
          ringColor: ringColor,
        );

        return GestureDetector(
          onTap: () => onPressed(index),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: _circleSize.widthMultiplier,
                height: _circleSize.widthMultiplier,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      imagePath == null
                          ? fillColor
                          : ringColor.withValues(alpha: 0.15),
                  border: Border.all(
                    color:
                        isSelected
                            ? ringColor
                            : ringColor.withValues(alpha: 0.5),
                    width: isSelected ? 2.5 : 1.5,
                  ),
                  image:
                      imagePath != null
                          ? DecorationImage(
                            image: AssetImage(imagePath),
                            fit: BoxFit.cover,
                            colorFilter: _brightenFilterFor(imagePath),
                          )
                          : null,
                ),
                child:
                    imagePath == null
                        ? Center(
                          child: Icon(
                            icon,
                            size: 24,
                            color:
                                isSelected
                                    ? ringColor
                                    : isDark
                                    ? AppColors.neutral06
                                    : AppColors.neutral04,
                          ),
                        )
                        : null,
              ),
              4.toVerticalSizedBox,
              ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: _circleSize.widthMultiplier,
                  maxWidth: _labelMaxWidth.widthMultiplier,
                ),
                child: Text(
                  tags[index],
                  style: labelStyle.copyWith(color: textColor),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  softWrap: true,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

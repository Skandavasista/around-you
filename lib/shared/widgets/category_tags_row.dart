import 'package:flutter/material.dart';
import 'package:around_you/constants/image_path.dart';

/// Category selector. Keeps the original public API and category ordering.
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
    'All', 'Regular', 'Emergency', 'Lost and Found', 'Rental',
    'Drop A Memory', 'Local Events',
  ];
  static const bloggerLabels = [
    'All', 'Restaurant and Hotel', 'Fast Food and Street Food', 'Travel',
    'Fashion and Apparel', 'Cafe and Parlours', 'Resorts ', 'Pub',
  ];
  static const organizationLabels = [
    'All', 'Shopping and Lifestyle', 'Food and Beverage', 'Health and Beauty',
    'Home and Livings', 'Education and Training', 'Real Estate and PG',
    'Automotive', 'Technology and IT', 'Travel and Tourism',
    'Sports and Outdoor', 'Arts and Entertainment',
    'Pet Care and Animal Care', 'Non - Profit and Community',
    'Events and Exhibitions', 'Fitness and Recreation', 'Others',
  ];

  static const List<String> userCategoryImages = [
    ImagePath.nearBy, ImagePath.regular, ImagePath.emergency,
    ImagePath.lostAndFound, ImagePath.rentals,
    ImagePath.dropAMemory, ImagePath.localEvent,
  ];
  static const List<String> bloggerCategoryImages = [
    ImagePath.nearBy, ImagePath.restaurantAndHotel,
    ImagePath.fastFoodAndStreetFood, ImagePath.bloggerTravel,
    ImagePath.fashionAndApparel, ImagePath.cafeAndParlours,
    ImagePath.resorts, ImagePath.pub,
  ];
  static const List<String> organizationCategoryImages = [
    ImagePath.nearBy, ImagePath.orgShoppingAndLifestyle,
    ImagePath.orgFoodAndBeverage, ImagePath.orgHealthAndBeauty,
    ImagePath.orgHomeAndLiving, ImagePath.orgEducationAndTraining,
    ImagePath.orgRealEstateAndPg, ImagePath.orgAutomotive,
    ImagePath.orgTechnologyAndIt, ImagePath.orgTravelAndTourism,
    ImagePath.orgSportsAndOutdoor, ImagePath.orgArtsAndEntertainment,
    ImagePath.orgPetCareAndAnimalCare, ImagePath.orgNonProfitAndCommunity,
    ImagePath.orgEventsAndExhibitions, ImagePath.orgFitnessAndRecreation,
    ImagePath.orgOthers,
  ];

  static const Color accent = Color(0xFF24C72E);

  static Color labelColor({
    required bool isSelected,
    required bool isDark,
    required bool isTraveledMode,
    required Color ringColor,
  }) {
    if (isSelected) return accent;
    return isDark ? Colors.white : const Color(0xFF202020);
  }

  IconData _iconFor(String label) {
    switch (label.trim().toLowerCase()) {
      case 'all': return Icons.radar_rounded;
      case 'regular': return Icons.camera_alt_outlined;
      case 'shopping and lifestyle': return Icons.shopping_bag_outlined;
      case 'restaurant and hotel': return Icons.restaurant_outlined;
      case 'events and activities':
      case 'events and exhibitions':
      case 'local events': return Icons.event_outlined;
      case 'emergency': return Icons.warning_amber_rounded;
      case 'lost and found': return Icons.search_rounded;
      case 'rental': return Icons.home_work_outlined;
      case 'drop a memory': return Icons.photo_camera_outlined;
      case 'travel': return Icons.travel_explore_outlined;
      case 'food and beverage': return Icons.fastfood_outlined;
      default: return Icons.grid_view_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = isDark || isTraveledMode;
    final mutedBorder = dark ? const Color(0xFF303030) : const Color(0xFFE5E5E5);
    final circleBackground = dark ? const Color(0xFF171717) : const Color(0xFFF7F7F7);
    final labelColor = dark ? Colors.white : const Color(0xFF171717);

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      itemCount: tags.length,
      separatorBuilder: (_, __) => const SizedBox(width: 10),
      itemBuilder: (context, index) {
        final selected = selectedIndex == index;
        final label = tags[index];
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => onPressed(index),
          child: SizedBox(
            width: 67,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? accent.withValues(alpha: 0.12) : circleBackground,
                    border: Border.all(
                      color: selected ? accent : mutedBorder,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Icon(
                    _iconFor(label),
                    color: selected ? accent : (dark ? Colors.white70 : Colors.black54),
                    size: 23,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? accent : labelColor,
                    fontSize: 10,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

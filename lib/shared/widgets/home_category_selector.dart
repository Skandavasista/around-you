import 'package:flutter/material.dart';

class HomeCategorySelector extends StatelessWidget {
  const HomeCategorySelector({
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

  static const Color green = Color(0xFF25C62A);

  static const List<String> fixedCategories = [
    'All',
    'Regular',
    'Shopping and Lifestyle',
    'Restaurant and Hotel',
  ];

  IconData _icon(String label) {
    final value = label.toLowerCase().trim();

    if (value == 'all') return Icons.adjust;
    if (value == 'jobs') return Icons.work_outline;
    if (value.contains('regular')) return Icons.camera_alt_outlined;
    if (value.contains('emergency')) return Icons.warning_amber_outlined;
    if (value.contains('lost')) return Icons.manage_search_outlined;
    if (value.contains('rental') || value.contains('property')) {
      return Icons.home_outlined;
    }
    if (value.contains('memory')) return Icons.favorite_border;
    if (value.contains('shopping') || value.contains('fashion')) {
      return Icons.shopping_bag_outlined;
    }
    if (value.contains('restaurant') || value.contains('food')) {
      return Icons.restaurant_outlined;
    }
    if (value.contains('event')) return Icons.event_outlined;
    if (value.contains('health') || value.contains('beauty')) {
      return Icons.spa_outlined;
    }
    if (value.contains('education')) return Icons.school_outlined;
    if (value.contains('automotive')) return Icons.directions_car_outlined;
    if (value.contains('technology')) return Icons.computer_outlined;
    if (value.contains('travel')) return Icons.landscape_outlined;
    if (value.contains('sport') || value.contains('fitness')) {
      return Icons.sports_basketball_outlined;
    }
    if (value.contains('art')) return Icons.palette_outlined;
    if (value.contains('pet')) return Icons.pets_outlined;
    if (value.contains('community') || value.contains('profit')) {
      return Icons.volunteer_activism_outlined;
    }
    if (value.contains('cafe')) return Icons.local_cafe_outlined;
    if (value.contains('resort')) return Icons.beach_access_outlined;
    if (value.contains('pub')) return Icons.sports_bar_outlined;

    return Icons.grid_view_outlined;
  }

  Widget _tile(
    String label,
    bool selected,
    bool dark, {
    bool seeAll = false,
  }) {
    final foreground = selected || seeAll
        ? (dark ? green : const Color(0xFF005610))
        : (dark ? Colors.white70 : Colors.black87);

    return LayoutBuilder(
      builder: (context, constraints) {
        final iconSize = constraints.maxWidth < 60 ? 42.0 : 50.0;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? green.withValues(alpha: 0.12)
                    : (dark
                        ? const Color(0xFF171717)
                        : const Color(0xFFF7F7F7)),
                border: Border.all(
                  color: selected || seeAll
                      ? green
                      : (dark ? Colors.white12 : Colors.black12),
                  width: selected ? 2 : 1,
                ),
              ),
              child: Icon(
                seeAll ? Icons.grid_view_rounded : _icon(label),
                color: foreground,
                size: 21,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9,
                height: 1.15,
                fontWeight:
                    selected ? FontWeight.w700 : FontWeight.w500,
                color: selected || seeAll
                    ? green
                    : (dark ? Colors.white : Colors.black87),
              ),
            ),
          ],
        );
      },
    );
  }

  // The sheet uses its own visual treatment so the compact Home row and
  // its selected-category indicator keep their existing sizes and colors.
  Color _sheetAccent(String label, bool dark) {
    final value = label.toLowerCase().trim();
    Color tone(int light, int night) => Color(dark ? night : light);

    if (value.contains('emergency')) return tone(0xFFB83245, 0xFFF16F7A);
    if (value.contains('lost')) return tone(0xFF94620D, 0xFFE8B64C);
    if (value.contains('memor')) return tone(0xFF7549B8, 0xFFB58AE9);
    if (value.contains('food') || value.contains('restaurant') ||
        value.contains('cafe')) return tone(0xFF95620B, 0xFFE8B64C);
    if (value.contains('health') || value.contains('beauty')) {
      return tone(0xFF087F70, 0xFF4DB9A5);
    }
    if (value.contains('home') || value.contains('living') ||
        value.contains('property') || value.contains('rental')) {
      return tone(0xFF5263A9, 0xFF8998E8);
    }
    if (value.contains('education')) return tone(0xFF7550B0, 0xFFB092E5);
    if (value.contains('automotive')) return tone(0xFF087E9C, 0xFF49BADA);
    if (value.contains('technology')) return tone(0xFF2765AB, 0xFF64A3E8);
    if (value.contains('travel')) return tone(0xFFAC4385, 0xFFD978B5);
    if (value.contains('sport')) return tone(0xFFB45030, 0xFFE88A6C);
    if (value.contains('art') || value.contains('entertainment')) {
      return tone(0xFFB13D6C, 0xFFE478A2);
    }
    if (value.contains('pet') || value.contains('animal')) {
      return tone(0xFF9C6B24, 0xFFD9A65C);
    }
    if (value.contains('profit') || value.contains('community')) {
      return tone(0xFF087F8F, 0xFF50B5C6);
    }
    if (value.contains('fitness')) return tone(0xFF627D18, 0xFFA9C35A);
    if (value.contains('shopping')) return tone(0xFF197548, 0xFF60CF8A);
    if (value.contains('event')) return tone(0xFF9B4C26, 0xFFF1A16E);
    return tone(0xFF576676, 0xFF9BAABA);
  }

  IconData _sheetIcon(String label) {
    final value = label.toLowerCase().trim();
    if (value.contains('memor')) return Icons.favorite_border;
    if (value.contains('home') || value.contains('living')) {
      return Icons.home_outlined;
    }
    if (value.contains('food')) return Icons.local_cafe_outlined;
    if (value.contains('fitness')) return Icons.fitness_center_outlined;
    return _icon(label);
  }

  Widget _sheetTile(
    String label,
    bool selected,
    bool dark, {
    required bool comingSoon,
  }) {
    final accent = comingSoon
        ? (dark ? Colors.white38 : Colors.black38)
        : _sheetAccent(label, dark);
    final titleColor = comingSoon
        ? (dark ? Colors.white54 : Colors.black54)
        : (dark ? const Color(0xFFF0F0F0) : const Color(0xFF222222));
    final displayLabel = label == 'Food and Beverage' ? 'Food' : label;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: comingSoon ? 0.04 : 0.13),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected ? green : accent.withValues(alpha: 0.20),
              width: selected ? 2 : 1,
            ),
          ),
          child: Icon(_sheetIcon(label), size: 26, color: accent),
        ),
        const SizedBox(height: 7),
        Text(
          displayLabel,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            height: 1.2,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: titleColor,
          ),
        ),
        if (comingSoon) ...[
          const SizedBox(height: 3),
          Text(
            'Coming soon',
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: dark ? const Color(0xFFE8B64C) : const Color(0xFF95620B),
            ),
          ),
        ],
      ],
    );
  }

  Widget _sheetCategoryItem(
    BuildContext sheetContext,
    int originalIndex,
    bool dark,
  ) {
    final isComingSoon = tags[originalIndex].contains('Coming soon');
    return InkWell(
      onTap: isComingSoon ? null : () {
        Navigator.of(sheetContext).pop();
        onPressed(originalIndex);
      },
      borderRadius: BorderRadius.circular(17),
      child: _sheetTile(
        isComingSoon ? 'Jobs' : tags[originalIndex],
        selectedIndex == originalIndex,
        dark,
        comingSoon: isComingSoon,
      ),
    );
  }

  void _openAll(BuildContext context, List<int> visibleIndexes) {
    final dark = isDark;

    // Exclude the categories currently shown in the main row, including
    // the dynamic fifth slot. Keep original indexes for API routing.
    final visible = visibleIndexes.toSet();
    final sheetIndexes = <int>[
      for (var i = 0; i < tags.length; i++)
        if (!visible.contains(i)) i,
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor:
          dark ? const Color(0xFF171717) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade600,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'All categories',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: dark ? Colors.white : Colors.black,
                        ),
                      ),
                    ),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: dark
                            ? const Color(0xFF252525)
                            : const Color(0xFFF1F2F3),
                      ),
                      tooltip: 'Close',
                      onPressed: () =>
                          Navigator.of(sheetContext).pop(),
                      icon: Icon(
                        Icons.close,
                        color: dark ? Colors.white : Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.fromLTRB(
                    8, 4, 8,
                    8 + MediaQuery.viewPaddingOf(sheetContext).bottom,
                  ),
                  itemCount: (sheetIndexes.length + 3) ~/ 4,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, row) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var column = 0; column < 4; column++)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: row * 4 + column >= sheetIndexes.length
                                  ? const SizedBox.shrink()
                                  : _sheetCategoryItem(
                                      sheetContext,
                                      sheetIndexes[row * 4 + column],
                                      dark,
                                    ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = isDark;

    // First four categories remain fixed.
    final fixedIndexes = <int>[];

    final featured = tags.contains('Jobs (Coming soon)')
        ? const ['All', 'Regular', 'Shopping and Lifestyle', 'Property and Rentals']
        : fixedCategories;
    for (final category in featured) {
      final index = tags.indexWhere(
        (tag) => tag.toLowerCase().trim() ==
            category.toLowerCase().trim(),
      );

      if (index >= 0) {
        fixedIndexes.add(index);
      }
    }

    // Fill missing fixed positions with available categories.
    for (var i = 0; i < tags.length && fixedIndexes.length < 4; i++) {
      if (!fixedIndexes.contains(i)) {
        fixedIndexes.add(i);
      }
    }

    // The fifth position displays the category selected from See All.
    // Otherwise, it displays the default fifth category.
    int? dynamicIndex;

    if (selectedIndex >= 0 &&
        selectedIndex < tags.length &&
        !fixedIndexes.contains(selectedIndex)) {
      dynamicIndex = selectedIndex;
    } else {
      for (var i = 0; i < tags.length; i++) {
        if (!fixedIndexes.contains(i)) {
          dynamicIndex = i;
          break;
        }
      }
    }

    final visibleIndexes = <int>[
      ...fixedIndexes,
      if (dynamicIndex != null) dynamicIndex,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final index in visibleIndexes)
              Expanded(
                child: InkWell(
                  onTap: () => onPressed(index),
                  child: _tile(
                    tags[index],
                    selectedIndex == index,
                    dark,
                  ),
                ),
              ),
            Expanded(
              child: InkWell(
                onTap: () => _openAll(context, visibleIndexes),
                child: _tile(
                  'See All',
                  false,
                  dark,
                  seeAll: true,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
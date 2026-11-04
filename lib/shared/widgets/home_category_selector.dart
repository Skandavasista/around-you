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

  // Fixed positions follow the categories supplied by HomeScreen.
  // HomeScreen already selects the appropriate list for the account role.
  // Do not reorder `tags`: their indexes are backend category identifiers.

  IconData _icon(String label) {
    final value = label.toLowerCase().trim();

    if (value == 'all') return Icons.adjust;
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
        ? green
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

  void _openAll(BuildContext context) {
    final dark = isDark || isTraveledMode;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor:
          dark ? const Color(0xFF121212) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return FractionallySizedBox(
          heightFactor: 0.82,
          child: Column(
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
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'All categories',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: dark ? Colors.white : Colors.black,
                        ),
                      ),
                    ),
                    IconButton(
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
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 22,
                    crossAxisSpacing: 2,
                    mainAxisExtent: 104,
                  ),
                  itemCount: tags.length > 1 ? tags.length - 1 : 0,
                  itemBuilder: (context, index) {
                    final originalIndex = index + 1;

                    return InkWell(
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        onPressed(originalIndex);
                      },
                      child: _tile(
                        tags[originalIndex],
                        selectedIndex == originalIndex,
                        dark,
                      ),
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
    final dark = isDark || isTraveledMode;

    // Use the first four entries of this role's list as fixed slots.
    // This preserves existing category indexes for the Cubit/API.
    final fixedIndexes = <int>[
      for (var i = 0; i < tags.length && i < 4; i++) i,
    ];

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
                onTap: () => _openAll(context),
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
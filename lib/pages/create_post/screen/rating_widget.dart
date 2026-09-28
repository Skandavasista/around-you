import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class StarRating extends StatelessWidget {
  final int maxRating;
  final double starSize;
  final Color? selectedColor;
  final Color? unselectedColor;
  final Function(int rating)? onRatingChanged;
  final int currentRating;

  const StarRating({
    super.key,
    this.maxRating = 5,
    this.starSize = 32,
    this.selectedColor,
    this.unselectedColor,
    this.onRatingChanged,
    this.currentRating = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (currentRating == 0)
          Padding(
            padding: EdgeInsets.only(left: 4.widthMultiplier),
            child: Text("Rating", style: CustomTextStyle.body2B()),
          ),
        4.toVerticalSizedBox,
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 8.widthMultiplier,
            vertical: 4.heightMultiplier,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.neutral07),
            borderRadius: BorderRadius.circular(24.radiusMultiplier),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(maxRating, (index) {
              return GestureDetector(
                onTap: () => onRatingChanged?.call(index + 1),
                child: Icon(
                  index < currentRating ? Icons.star : Icons.star_border_sharp,
                  size: starSize,
                  color:
                      index < currentRating
                          ? selectedColor ?? AppColors.primary01
                          : unselectedColor ?? AppColors.neutral05,
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

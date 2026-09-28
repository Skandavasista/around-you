import 'package:around_you/responsive/app_screen_util.dart';
import 'package:flutter/material.dart';

class _AppTextStyles {
  static const TextStyle medium = TextStyle(
    fontWeight: FontWeight.w500,
    fontFamily: 'Poppins',
  );

  static const TextStyle semiBold = TextStyle(
    fontWeight: FontWeight.w600,
    fontFamily: 'Poppins',
  );

  static const TextStyle regular = TextStyle(
    fontWeight: FontWeight.w400,
    fontFamily: 'Poppins',
  );
  static const TextStyle bold = TextStyle(
    fontWeight: FontWeight.w700,
    fontFamily: 'Poppins',
  );

  static const TextStyle outfitBold = TextStyle(
    fontWeight: FontWeight.w700,
    fontFamily: 'Outfit',
  );

  static const TextStyle outfitRegular = TextStyle(
    fontWeight: FontWeight.w400,
    fontFamily: 'Outfit',
  );
  static const TextStyle phuduSemiBold = TextStyle(
    fontWeight: FontWeight.w600,
    fontFamily: 'Phudu',
  );
}

class CustomTextStyle {
  // ************************* HEADINGS ***************************//
  static TextStyle heading1R({Color? color}) => _AppTextStyles.regular.copyWith(
    fontSize: 32.textMultiplier,
    color: color,
  );

  static TextStyle heading2R({Color? color}) => _AppTextStyles.regular.copyWith(
    fontSize: 24.textMultiplier,
    color: color,
  );
  static TextStyle heading2B({Color? color}) =>
      _AppTextStyles.bold.copyWith(fontSize: 24.textMultiplier, color: color);

  static TextStyle heading3R({Color? color}) => _AppTextStyles.regular.copyWith(
    fontSize: 18.textMultiplier,
    color: color,
  );
  static TextStyle heading3B({Color? color}) =>
      _AppTextStyles.bold.copyWith(fontSize: 18.textMultiplier, color: color);

  static TextStyle heading4R({Color? color}) => _AppTextStyles.regular.copyWith(
    fontSize: 16.textMultiplier,
    color: color,
  );

  static TextStyle heading5R({Color? color}) => _AppTextStyles.regular.copyWith(
    fontSize: 14.textMultiplier,
    color: color,
  );

  static TextStyle heading6R({Color? color}) => _AppTextStyles.regular.copyWith(
    fontSize: 12.textMultiplier,
    color: color,
  );

  static TextStyle heading1M({Color? color}) =>
      _AppTextStyles.medium.copyWith(fontSize: 32.textMultiplier);
  static TextStyle heading1B({Color? color}) =>
      _AppTextStyles.bold.copyWith(fontSize: 32.textMultiplier, color: color);
  static TextStyle heading1OB({Color? color}) =>
      _AppTextStyles.bold.copyWith(fontSize: 32.textMultiplier, color: color);

  static TextStyle heading2M({Color? color}) =>
      _AppTextStyles.medium.copyWith(fontSize: 24.textMultiplier, color: color);

  static TextStyle heading2SemiBold({Color? color}) => _AppTextStyles.semiBold
      .copyWith(fontSize: 24.textMultiplier, color: color);

  static TextStyle heading3M({Color? color}) =>
      _AppTextStyles.medium.copyWith(fontSize: 18.textMultiplier, color: color);
  static TextStyle heading3SemiBold({Color? color}) =>
      _AppTextStyles.medium.copyWith(fontSize: 20.textMultiplier, color: color);

  static TextStyle heading4M({Color? color}) =>
      _AppTextStyles.medium.copyWith(fontSize: 16.textMultiplier, color: color);

  static TextStyle heading5M({Color? color, TextDecoration? textDecoration}) =>
      _AppTextStyles.medium.copyWith(
        fontSize: 14.textMultiplier,
        color: color,
        height: 21 / 14,
        decoration: textDecoration,
      );

  static TextStyle heading5SemiBold({
    Color? color,
    TextDecoration? textDecoration,
  }) => _AppTextStyles.semiBold.copyWith(
    fontSize: 14.textMultiplier,
    color: color,
    height: 21 / 14,
    decoration: textDecoration,
  );

  static TextStyle heading6M({Color? color}) =>
      _AppTextStyles.medium.copyWith(fontSize: 12.textMultiplier, color: color);

  static TextStyle body1SemiBold({Color? color}) => _AppTextStyles.semiBold
      .copyWith(fontSize: 18.textMultiplier, color: color);

  static TextStyle body2SemiBold({Color? color}) => _AppTextStyles.semiBold
      .copyWith(fontSize: 14.textMultiplier, color: color);

  static TextStyle body3SemiBold({Color? color}) => _AppTextStyles.semiBold
      .copyWith(fontSize: 12.textMultiplier, color: color);

  static TextStyle body4SemiBold({Color? color}) => _AppTextStyles.semiBold
      .copyWith(fontSize: 10.textMultiplier, color: color);

  static TextStyle body1M({Color? color}) =>
      _AppTextStyles.medium.copyWith(fontSize: 16.textMultiplier, color: color);

  static TextStyle body1B({Color? color}) =>
      _AppTextStyles.bold.copyWith(fontSize: 16.textMultiplier, color: color);

  static TextStyle body2M({Color? color}) =>
      _AppTextStyles.medium.copyWith(fontSize: 14.textMultiplier, color: color);
  static TextStyle body2B({Color? color}) =>
      _AppTextStyles.bold.copyWith(fontSize: 14.textMultiplier, color: color);

  static TextStyle body3M({Color? color}) =>
      _AppTextStyles.medium.copyWith(fontSize: 12.textMultiplier, color: color);

  static TextStyle body4M({Color? color}) =>
      _AppTextStyles.medium.copyWith(fontSize: 10.textMultiplier, color: color);

  static TextStyle body1R({Color? color, TextDecoration? textDecoration}) =>
      _AppTextStyles.regular.copyWith(
        fontSize: 16.textMultiplier,
        color: color,
        decoration: textDecoration,
      );

  static TextStyle body2R({Color? color, double? letterSpacing}) =>
      _AppTextStyles.regular.copyWith(
        fontSize: 12.textMultiplier,
        color: color,
        letterSpacing: letterSpacing ?? 0,
      );

  static TextStyle body3R({Color? color, TextDecoration? textDecoration}) =>
      _AppTextStyles.regular.copyWith(
        fontSize: 12.textMultiplier,
        color: color,
        height: 18 / 12,
        decoration: textDecoration,
      );

  static TextStyle body4R({Color? color, double? fontSize}) => _AppTextStyles
      .regular
      .copyWith(fontSize: fontSize ?? 10.textMultiplier, color: color);

  static TextStyle outfitBold() => _AppTextStyles.outfitBold.copyWith(
    fontSize: 56.textMultiplier,
    height: 56 / 56,
    letterSpacing: -0.61,
  );
  static TextStyle phuduBold() => _AppTextStyles.phuduSemiBold.copyWith(
    fontSize: 56.textMultiplier,
    height: 56 / 56,
    letterSpacing: -0.61,
  );

  static TextStyle outfitRegular({Color? color}) => _AppTextStyles.outfitRegular
      .copyWith(fontSize: 14.textMultiplier, height: 19.6 / 12);
}

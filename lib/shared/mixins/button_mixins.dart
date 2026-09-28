import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:flutter/material.dart';

mixin ButtonMixin {
  /// Buttons Height based on button size
  double buttonHeight(ButtonSize size) {
    return switch (size) {
      ButtonSize.large => 52,
      ButtonSize.medium => 40,
      ButtonSize.small => 32,
    };
  }

  /// Background color for button
  ///
  /// The props has some value, depending upon that background color is deciding
  ///
  /// The [props] argument must not be null.
  Color? backgroundColor(CustomButtonPropsModel props) {
    // only disable and primary has bg color
    if (props.isDisabled && props.buttonType == ButtonType.primary) {
      return AppColors.neutral07;
    } else if (props.color != null) {
      return props.color!;
    }
    return switch (props.buttonType) {
      ButtonType.primary => AppColors.primary01,
      _ => AppColors.neutral09,
    };
  }

  /// Shape and border for button
  /// The [props] argument must not be null.
  OutlinedBorder? buttonShape(CustomButtonPropsModel props) {
    return switch (props.buttonType) {
      ButtonType.primary => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(props.radius),
      ),
      ButtonType.secondary => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(props.radius),
        side: BorderSide(
          color:
              props.borderColor != null
                  ? props.borderColor!
                  : props.isDisabled
                  // ignore: deprecated_member_use
                  ? AppColors.secondary01.withOpacity(0.4)
                  : AppColors.secondary01,
          width: 1,
        ),
      ),
      ButtonType.tertiary => null,
    };
  }

  EdgeInsetsGeometry? padding(CustomButtonPropsModel props) {
    if (props.padding != null) {
      return props.padding!;
    }
    return null;
  }
}

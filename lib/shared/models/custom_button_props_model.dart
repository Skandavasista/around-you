import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:flutter/material.dart';

class CustomButtonPropsModel {
  Color? color;
  IconData? icon;
  bool isLeadingIcon;
  bool isLoading;
  bool isDisabled;
  double width;
  double? height;
  String text;
  EdgeInsetsGeometry? padding;
  VoidCallback onPressed;
  ButtonSize buttonSize;
  ButtonType buttonType;
  double radius;
  TextStyle? textStyle;
  Widget? child;
  Color? borderColor;

  CustomButtonPropsModel({
    this.color,
    this.icon,
    this.isLeadingIcon = true,
    this.isLoading = false,
    this.isDisabled = false,
    this.width = double.infinity,
    this.height,
    required this.text,
    required this.onPressed,
    this.buttonSize = ButtonSize.medium,
    this.buttonType = ButtonType.primary,
    this.padding,
    this.textStyle,
    this.radius = 8,
    this.child,
    this.borderColor,
  });
}

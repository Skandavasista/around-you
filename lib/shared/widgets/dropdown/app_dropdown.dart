import 'package:around_you/constants/image_path.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';

class AppDropdown<T> extends StatefulWidget {
  final List<T> list;
  final String? hintText;
  final bool? isRequired;
  final String? errorText;
  final void Function(T? value)? callback;
  final T? selectedValue;
  final TextStyle? hintTextStyle;
  final EdgeInsetsGeometry? contentPadding;
  final Color? fillColor;
  final String? title;
  final TextStyle? titleTextStyle;
  final Color? borderColor;
  final Color? iconColor;
  final String? icon;
  final bool disabled;

  const AppDropdown({
    super.key,
    required this.list,
    this.hintText,
    this.isRequired = false,
    this.errorText,
    this.callback,
    this.selectedValue,
    this.hintTextStyle,
    this.contentPadding,
    this.fillColor,
    this.title,
    this.titleTextStyle,
    this.borderColor,
    this.icon,
    this.iconColor,
    this.disabled = false,
  });

  @override
  State<AppDropdown> createState() => _AppDropdownState<T>();
}

class _AppDropdownState<T> extends State<AppDropdown<T>> {
  T? dropdownValue;

  @override
  void didUpdateWidget(covariant AppDropdown<T> oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.selectedValue == null && dropdownValue != null) {
      setState(() => dropdownValue = null);
    } else if (widget.selectedValue != oldWidget.selectedValue) {
      setState(() => dropdownValue = widget.selectedValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final isDisabled = widget.disabled;
    final effectiveColor =
        isDisabled
            ? AppColors.neutral11.withOpacity(0.2)
            : widget.fillColor ?? AppColors.neutral11.withOpacity(0.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.title?.isNotEmpty == true)
          Padding(
            padding: EdgeInsets.only(bottom: 8.heightMultiplier),
            child: RichText(
              text: TextSpan(
                text: widget.title ?? '',
                style: widget.titleTextStyle ?? CustomTextStyle.body1M(),
                children: [
                  if (widget.isRequired == true) const TextSpan(text: '*'),
                ],
              ),
            ),
          ),
        InputDecorator(
          isEmpty: dropdownValue == null && widget.selectedValue == null,
          decoration: InputDecoration(
            fillColor: effectiveColor,
            filled: true,
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(
                color:
                    widget.borderColor ??
                    (isDisabled
                        ? AppColors.neutral11.withOpacity(0.3)
                        : AppColors.neutral01),
              ),
              borderRadius: BorderRadius.circular(8.radiusMultiplier),
            ),
            contentPadding:
                widget.contentPadding ??
                EdgeInsets.symmetric(
                  horizontal: 16.widthMultiplier,
                  vertical: 4.heightMultiplier,
                ),
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.hintText ?? '',
                  style:
                      widget.hintTextStyle ??
                      CustomTextStyle.body4R().copyWith(
                        color:
                            isDisabled
                                ? AppColors.neutral11
                                : AppColors.neutral01,
                      ),
                ),
                if (widget.isRequired == true)
                  Text(
                    '*',
                    style: CustomTextStyle.body3R().copyWith(
                      color: AppColors.semantic01,
                    ),
                  ),
              ],
            ),
            errorText:
                widget.errorText?.isNotEmpty == true ? widget.errorText : null,
            errorStyle: CustomTextStyle.body3R().copyWith(
              color: AppColors.semantic01,
            ),
            floatingLabelBehavior: FloatingLabelBehavior.never,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.radiusMultiplier),
            ),
          ),
          child: AbsorbPointer(
            absorbing: isDisabled,
            child: DropdownButton<T>(
              menuMaxHeight: 300,
              borderRadius: BorderRadius.circular(18.radiusMultiplier),
              isExpanded: true,
              style: CustomTextStyle.body2R().copyWith(
                color: isDisabled ? AppColors.neutral11 : AppColors.neutral01,
              ),
              elevation: 2,
              icon:
                  widget.icon?.isNotEmpty == true
                      ? widget.icon!.contains('offer')
                          ? ImageLoader.assetSvg(
                            widget.icon ?? '',
                            color: widget.iconColor,
                          )
                          : ImageLoader.asset(ImagePath.dropDowns)
                      : Icon(
                        Icons.keyboard_arrow_down_sharp,
                        size: 20.widthMultiplier,
                        color:
                            isDisabled
                                ? AppColors.neutral11
                                : widget.iconColor ?? AppColors.neutral01,
                      ),
              dropdownColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
              underline: const SizedBox.shrink(),
              value: dropdownValue ?? widget.selectedValue,
              items:
                  widget.list
                      .map(
                        (item) => DropdownMenuItem<T>(
                          value: item,
                          child: Text(
                            '$item',
                            style: CustomTextStyle.body2R().copyWith(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral01,
                            ),
                          ),
                        ),
                      )
                      .toList(),
              onChanged:
                  isDisabled
                      ? null
                      : (T? value) {
                        setState(() => dropdownValue = value);
                        widget.callback?.call(value);
                      },
            ),
          ),
        ),
      ],
    );
  }
}

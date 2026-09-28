import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class CustomPopupMenuButton<T> extends StatefulWidget {
  final Widget child;
  final List<T> list;
  final void Function(T? value) callback;
  final T? selectedValue;
  const CustomPopupMenuButton({
    super.key,
    required this.child,
    required this.list,
    required this.callback,
    this.selectedValue,
  });

  @override
  State<CustomPopupMenuButton> createState() => _CustomPopupMenuButtonState();
}

class _CustomPopupMenuButtonState<T> extends State<CustomPopupMenuButton<T>> {
  T? menuValue;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Theme(
      data: Theme.of(context).copyWith(
        highlightColor: AppColors.primary01.withOpacity(0.12),
        canvasColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      ),
      child: PopupMenuButton<T>(
        enabled: true,
        offset: Offset(0, 18.heightMultiplier),
        color: isDark ? AppColors.neutral01 : AppColors.neutral09,
        elevation: 6,
        initialValue: menuValue,
        shadowColor: AppColors.black,
        surfaceTintColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        itemBuilder:
            (context) => List.generate(
              widget.list.length,
              (index) => PopupMenuItem<T>(
                value: widget.list[index],
                child:
                    widget.list[index] is Widget
                        ? widget.list[index] as Widget
                        : Text(
                          '${widget.list[index]}',
                          style: CustomTextStyle.body2M().copyWith(
                            color: AppColors.neutral04,
                          ),
                        ),
              ),
            ),
        onSelected: (value) {
          setState(() {
            menuValue = value ?? widget.list.first;
          });
          widget.callback(value);
        },
        child: AbsorbPointer(child: widget.child),
      ),
    );
  }
}

import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String? errorText;
  final bool? isEnabled;
  final Function(String? value)? onChanged;
  final bool? readOnly;
  const CustomTextField({
    super.key,
    required this.controller,
    this.errorText,
    this.isEnabled,
    this.onChanged,
    this.readOnly,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: readOnly ?? false,
      enabled: isEnabled,
      onChanged: onChanged,
      controller: controller,
      decoration: InputDecoration(
        errorText: errorText?.isNotEmpty == true ? errorText : null,
        labelText: '',
        labelStyle: CustomTextStyle.body3R(color: AppColors.neutral01),
        enabled: true,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        prefixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.only(left: 16, right: 12),
              margin: const EdgeInsets.only(right: 12),
              decoration: const BoxDecoration(
                border: Border(
                  right: BorderSide(width: 1, color: Color(0xFF424C45)),
                ),
              ),
              child: Text(
                '+91',
                style: CustomTextStyle.body1R(color: AppColors.neutral03),
              ),
            ),
          ],
        ),
        border: OutlineInputBorder(
          borderSide: BorderSide(color: AppColors.primary01),
          borderRadius: BorderRadius.circular(8.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: AppColors.primary01),
          borderRadius: BorderRadius.circular(8.0),
        ),
      ),
      keyboardType: TextInputType.phone,
      inputFormatters: [
        LengthLimitingTextInputFormatter(10),
        FilteringTextInputFormatter.digitsOnly,
      ],
    );
  }
}

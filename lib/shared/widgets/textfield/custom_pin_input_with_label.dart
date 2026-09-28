import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:pinput/pinput.dart';

class CustomPinInputWithLabel extends StatefulWidget {
  const CustomPinInputWithLabel({
    super.key,
    this.filledInputLabel,
    this.unfilledInputLabel,
    required this.pinController,
    this.length = 4,
    this.actions = const [],
    this.onChange,
    this.isPinInputCenter = false,
    this.pinGapWidth,
    this.isSecured = false,
    this.errorText,
  });

  /// Text to show when pin input is filled
  final String? filledInputLabel;

  /// Text to show when input field is not filled
  final String? unfilledInputLabel;

  /// Controller for pin input text field
  final TextEditingController pinController;

  /// Length of the pin inputs [Default is 4]
  final int length;

  /// Widgets to show right of the pin inputs to perfom actions
  final List<Widget> actions;

  /// Function callback when input field changes
  final Function(String val)? onChange;

  /// boolean to set the alignment of the pinput
  final bool isPinInputCenter;

  ///use this widget for gap in pin boxes
  final double? pinGapWidth;

  ///use this variable to secure the text
  final bool isSecured;

  final String? errorText;

  @override
  State<CustomPinInputWithLabel> createState() =>
      _CustomPinInputWithLabelState();
}

class _CustomPinInputWithLabelState extends State<CustomPinInputWithLabel> {
  final focusNode = FocusNode();

  @override
  void initState() {
    widget.pinController.addListener(() {
      // Rebuild widget when input changes to refresh label state
      setState(() {});
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final focusedBorderColor = AppColors.primary01;
    final fillColor = AppColors.neutral09;
    final borderColor = AppColors.neutral02;

    final defaultPinTheme = PinTheme(
      width: 50.widthMultiplier,
      height: 46.heightMultiplier,
      textStyle: CustomTextStyle.heading2M(),
      decoration: BoxDecoration(
        color: fillColor,

        border: Border(
          bottom: BorderSide(color: borderColor, width: 2.widthMultiplier),
        ),
      ),
    );
    return Column(
      children: [
        if (widget.filledInputLabel != null &&
            widget.unfilledInputLabel != null)
          Align(
            alignment: Alignment.topLeft,
            child: Opacity(
              opacity:
                  widget.pinController.text.length != widget.length ? 1 : 0.34,
              child: Text(
                widget.pinController.text.length != widget.length
                    ? widget.filledInputLabel ?? ''
                    : widget.unfilledInputLabel ?? '',
                style: CustomTextStyle.body1M(),
              ),
            ),
          ),
        if (widget.filledInputLabel != null &&
            widget.unfilledInputLabel != null)
          8.toVerticalSizedBox,
        Row(
          mainAxisAlignment:
              widget.isPinInputCenter
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
          children: [
            Flexible(
              child: Pinput(
                forceErrorState:
                    widget.errorText?.isNotEmpty == true ? true : false,
                errorText:
                    widget.errorText?.isNotEmpty == true
                        ? widget.errorText
                        : null,
                obscureText: widget.isSecured,
                length: widget.length,
                separatorBuilder: (index) {
                  return (widget.pinGapWidth ?? 12).toHorizontalSizedBox;
                },
                // obscuringWidget: ImageLoader.assetSvg(ImagePath.bulletIcon, color: AppColors.chineseBlack),
                controller: widget.pinController,
                focusNode: focusNode,

                defaultPinTheme: defaultPinTheme,
                // separator: SizedBox(width: (widget.pinGapWidth ?? 12) * SizeConfig.widthMultiplier!),
                // preFilledWidget: Text(
                //   '_',
                //   style: theme.textStyle.text20w400body.copyWith(
                //     color: theme.colors.onPrimary.shade700,
                //   ),
                // ),
                hapticFeedbackType: HapticFeedbackType.lightImpact,
                onChanged: (value) {
                  widget.onChange?.call(value);
                },
                focusedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    border: Border(
                      bottom: BorderSide(
                        color: focusedBorderColor,
                        width: 2.widthMultiplier,
                      ),
                    ),
                  ),
                ),
                submittedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    border: Border(
                      bottom: BorderSide(
                        color: borderColor,
                        width: 2.widthMultiplier,
                      ),
                    ),
                  ),
                ),
                errorPinTheme: defaultPinTheme.copyBorderWith(
                  border: Border(
                    bottom: BorderSide(
                      color: AppColors.semantic01,
                      width: 2.widthMultiplier,
                    ),
                  ),
                ),
              ),
            ),
            ...widget.actions,
          ],
        ),
      ],
    );
  }
}

import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/mixins/button_mixins.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:flutter/material.dart';

class CustomButtonWidget extends StatefulWidget {
  final CustomButtonPropsModel props;
  const CustomButtonWidget({super.key, required this.props});

  @override
  State<CustomButtonWidget> createState() => _CustomButtonWidgetState();
}

class _CustomButtonWidgetState extends State<CustomButtonWidget>
    with ButtonMixin {
  bool isLoading = false;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.props.height ?? buttonHeight(widget.props.buttonSize),
      width: widget.props.width,
      child: TextButton(
        onPressed: () async {
          if (widget.props.isDisabled || isLoading) return;
          final Function() currentFunction = widget.props.onPressed;
          // if future on pressed
          if (currentFunction is Future Function()) {
            setState(() {
              isLoading = true;
            });
            await currentFunction();
            setState(() {
              isLoading = false;
            });
          }
          // anything else
          else {
            currentFunction();
          }
        },
        style: TextButton.styleFrom(
          backgroundColor: backgroundColor(widget.props),
          shape: buttonShape(widget.props),
          minimumSize: const Size(0, 0),
          padding: padding(widget.props),
        ),
        child:
            isLoading || widget.props.isLoading == true
                ? SizedBox(
                  width: 25.widthMultiplier,
                  height: 25.heightMultiplier,
                  child: CircularProgressIndicator(
                    strokeAlign: CircularProgressIndicator.strokeAlignCenter,
                    strokeWidth: 3.radiusMultiplier,
                    color: AppColors.neutral09,
                  ),
                )
                : (widget.props.child ??
                    Text(widget.props.text, style: widget.props.textStyle)),
      ),
    );
  }
}

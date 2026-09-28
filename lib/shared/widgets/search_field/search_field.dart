import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:equatable/equatable.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../utils/image_loader.dart';

//todo kashif work on the documentation of this file
// ignore: must_be_immutable
class AppSearchTextField extends StatefulWidget {
  /// This variable is used to show title if text field has [focus] or [isFilled]
  /// then title will be shown outside the text field else it will be shown as hint text
  final String? title;
  final String? helperText;

  final String? prefixText;

  ///use this to secure the text field
  final bool isSecure;

  ///this will hold max length for characters in text field
  final int maxLength;

  ///hint text will show hint for the text
  final String? hint;

  ///use this top changw inputType and keyboard type
  final TextInputType? inputType;

  ///use this variable to give some initial text to textField
  final String? initValue;

  ///this variable holds the suffix icon widget
  final Widget? suffix;

  ///use this variable to provide prefix svg icon path
  ///Note:- always use SVG here
  final String? prefixIconPath;

  ///Text editing controller
  final TextEditingController controller;

  ///validator
  final String? Function(String? value)? validator;

  ///this will get triggered when text field is changed
  final Function(String)? onChanged;

  ///this method will be called when input is completed
  final Function(String)? onSaved;

  ///this will hold all the text input formatters
  final List<TextInputFormatter>? inputFormatters;

  ///this will hold max line
  final int? maxLines;

  ///this will enable and disable textformfield
  final bool? isEnabled;

  ///Use this variable to change the scale of suffix icon if the icon is small we can also decrease the scale
  ///EX:- 1.2 will increase the scale of icon by 20%
  final double? suffixIconScale;

  ///this variable will hold input info like EX:- mobile number should be 10 digit
  final String? inputInformation;

  // ignore: constant_identifier_names
  static const int MAX_LENGTH = 500;

  ///Default value = TextCapitalization.none
  final TextCapitalization? textCapitalization;

  ///Use this variable to and provide string and this with match the keyboard according to string
  final String? dynamicKeyboardText;

  ///use this variable to enable copy icon
  final bool? wantCopyIcon;

  ///this variable will work when [wantCopyIcon] is true when that copy icon is tapped we get callback
  final VoidCallback? onCopyTapped;

  ///this variable will make text field  as [readOnly] when true
  final bool? readOnly;

  ///Make this variable true if want to remove border from text field
  final bool? disableBorder;

  final String? errorText;

  final TextInputAction? textInputAction;

  final Widget? prefix;

  final double? minPrefixWidth;

  final bool? wantFocusValidation;

  TextStyle? hintStyle;

  //text field baclkground color
  final Color? fillColor;
  final Color? borderColor;

  AppSearchTextField({
    super.key,
    this.title,
    this.disableBorder,
    this.wantCopyIcon,
    this.readOnly,
    this.onCopyTapped,
    this.textInputAction,
    this.dynamicKeyboardText,
    this.textCapitalization,
    this.inputInformation,
    this.hint,
    this.helperText,
    this.prefixText,
    this.inputType,
    this.initValue = '',
    this.isSecure = false,
    required this.controller,
    this.validator,
    this.maxLength = MAX_LENGTH,
    this.onChanged,
    this.onSaved,
    this.inputFormatters,
    this.suffix,
    this.prefixIconPath,
    this.maxLines,
    this.suffixIconScale = 1,
    this.isEnabled = true,
    this.errorText,
    this.prefix,
    this.minPrefixWidth,
    this.wantFocusValidation,
    this.hintStyle,
    this.fillColor,
    this.borderColor,
  });

  @override
  // ignore: library_private_types_in_public_api
  _AppSearchTextFieldState createState() => _AppSearchTextFieldState();
}

class _AppSearchTextFieldState extends State<AppSearchTextField> {
  final FocusNode _focusNode = FocusNode();
  final FocusNode _focusNodeKeyboard = FocusNode();

  double borderSize = 1;
  late Color normalColor;
  late Color errorColor;

  late Color labelColor;
  BoxBorder? border = Border.all(color: AppColors.neutral06);
  late Color mainColor;
  bool fieldHasFocus = false;
  bool inputHasError = false;
  String? errorText;
  GlobalKey<FormState> formKey = GlobalKey<FormState>();
  bool removeValidation = false;
  TextCapitalization? textCapitalization;
  TextInputType? inputType;

  @override
  void initState() {
    normalColor = AppColors.neutral09;
    errorColor = AppColors.supporting05;
    labelColor = AppColors.neutral06;
    mainColor = AppColors.neutral09;

    textCapitalization = widget.textCapitalization;

    if (widget.errorText?.isNotEmpty == true) {
      errorText = widget.errorText;
    } else {
      errorText = null;
    }
    inputHasError = errorText != null ? true : false;
    // checkFieldState();
    super.initState();
  }

  @override
  void didUpdateWidget(oldWidget) {
    if (widget.errorText?.isNotEmpty == true) {
      errorText = widget.errorText;
    } else {
      errorText = null;
    }
    inputHasError = errorText != null ? true : false;
    // checkFieldState();
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Focus(
          focusNode: _focusNode,
          child: TextFormField(
            readOnly: widget.readOnly ?? false,
            onFieldSubmitted: (va) {
              if (widget.textInputAction != TextInputAction.done) {
                FocusScope.of(context).nextFocus();
              }
            },
            textAlignVertical: TextAlignVertical.center,
            textInputAction: widget.textInputAction ?? TextInputAction.next,
            textCapitalization: textCapitalization ?? TextCapitalization.none,
            enabled: widget.isEnabled,
            controller: widget.controller,
            focusNode: _focusNodeKeyboard,
            autocorrect: false,
            obscureText: widget.isSecure,
            keyboardType: inputType,
            cursorColor: AppColors.primary01,
            style: CustomTextStyle.body2M(),
            maxLength: widget.maxLength,
            inputFormatters: widget.inputFormatters,
            maxLines: widget.maxLines ?? 1,
            onChanged: (text) {
              widget.onChanged?.call(text);
              TextInputType? tempInputType = inputType;
              if (widget.dynamicKeyboardText != null &&
                  widget.dynamicKeyboardText?.isNotEmpty == true) {
                try {
                  if (int.tryParse(
                        widget.dynamicKeyboardText?[widget
                                .controller
                                .text
                                .length] ??
                            '',
                      ) !=
                      null) {
                    tempInputType = TextInputType.number;
                  } else {
                    if (RegExp(r'[A-Z]').hasMatch(
                      widget.dynamicKeyboardText?[widget
                              .controller
                              .text
                              .length] ??
                          '',
                    )) {
                      ///this will open capital texted keyboard
                      textCapitalization = TextCapitalization.characters;
                    } else {
                      ///this will open small texted keyboard
                      textCapitalization = TextCapitalization.none;
                    }
                    tempInputType = TextInputType.text;
                  }
                } catch (e) {
                  tempInputType = TextInputType.text;
                  textCapitalization = TextCapitalization.none;
                }
                if (inputType != tempInputType) {
                  inputType = tempInputType;
                  setState(() {
                    setState(() {
                      _focusNodeKeyboard.unfocus();
                      Future.delayed(const Duration(milliseconds: 50)).then((
                        value,
                      ) {
                        _focusNodeKeyboard.canRequestFocus;
                        _focusNodeKeyboard.requestFocus();
                      });
                    });
                  });
                }
              }
            },
            decoration: InputDecoration(
              suffixIconConstraints: BoxConstraints(
                minHeight: 24.heightMultiplier,
                minWidth: 36.widthMultiplier,
              ),
              errorText: widget.errorText?.isNotEmpty == true ? '' : null,
              errorStyle: const TextStyle(height: 0),
              errorMaxLines: 1,
              prefixIconConstraints:
                  widget.minPrefixWidth == null
                      ? null
                      : BoxConstraints(maxWidth: widget.minPrefixWidth!),
              prefixIcon: widget.prefix,
              isCollapsed: true,
              filled: true,
              prefix:
                  ((widget.prefixIconPath != null && _focusNode.hasFocus) ||
                          (widget.prefixIconPath != null &&
                              widget.controller.text.isNotEmpty == true))
                      ? Transform.scale(
                        scale: 1.6,
                        child: Container(
                          margin: EdgeInsets.only(
                            left: 4.widthMultiplier,
                            right: 12.widthMultiplier,
                          ),
                          child: ImageLoader.assetSvg(
                            widget.prefixIconPath ?? '',
                            width: 12.widthMultiplier,
                            height: 12.heightMultiplier,
                          ),
                        ),
                      )
                      : null,
              fillColor: AppColors.neutral09,
              counterText: '',
              helperText: widget.helperText,
              prefixText: widget.prefixText,
              suffixIcon: widget.suffix,
              labelText: widget.hint,
              hintStyle: CustomTextStyle.body2R(color: AppColors.neutral01),
              labelStyle:
                  widget.hintStyle ??
                  CustomTextStyle.body2R(color: AppColors.neutral06),
              floatingLabelBehavior: FloatingLabelBehavior.never,
              disabledBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  width: 1.widthMultiplier,
                  color: Colors.transparent,
                ),
                borderRadius: BorderRadius.circular(8.radiusMultiplier),
              ),
              contentPadding: EdgeInsets.symmetric(
                vertical: 12.heightMultiplier,
                horizontal: 16.widthMultiplier,
              ),
              border: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      widget.disableBorder == true
                          ? Colors.transparent
                          : AppColors.neutral06,
                  width: 1.widthMultiplier,
                ),
                borderRadius: BorderRadius.circular(8.radiusMultiplier),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      widget.disableBorder == true
                          ? Colors.transparent
                          : AppColors.neutral06,
                  width: 1.widthMultiplier,
                ),
                borderRadius: BorderRadius.circular(8.radiusMultiplier),
              ),
              errorBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  width: 1.widthMultiplier,
                  color:
                      widget.disableBorder == true
                          ? Colors.transparent
                          : AppColors.supporting05,
                ),
                borderRadius: BorderRadius.circular(8.radiusMultiplier),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      widget.disableBorder == true
                          ? Colors.transparent
                          : AppColors.neutral06,
                  width: 1.widthMultiplier,
                ),
                borderRadius: BorderRadius.circular(8.radiusMultiplier),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  width: 1.widthMultiplier,
                  color:
                      widget.disableBorder == true
                          ? Colors.transparent
                          : AppColors.supporting05,
                ),
                borderRadius: BorderRadius.circular(80.radiusMultiplier),
              ),
            ),
          ),
        ),
        if ((errorText != null && errorText?.isNotEmpty == true))
          Padding(
            padding: EdgeInsets.only(top: 8.heightMultiplier),
            child: Text(
              errorText ?? 'Email ID is not Valid',
              style: CustomTextStyle.body2R(color: AppColors.supporting05),
            ),
          ),
        if ((errorText?.isEmpty == true || errorText == null) &&
            (widget.inputInformation != null &&
                widget.inputInformation?.isNotEmpty == true) &&
            _focusNode.hasFocus == true)
          Padding(
            padding: EdgeInsets.only(top: 6.heightMultiplier),
            child: Text(
              widget.inputInformation ?? '',
              style: CustomTextStyle.body2R(),
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }
}

class FieldState<T> extends Equatable {
  final T value;
  final bool isActive;
  final String error;

  const FieldState({
    required this.value,
    this.isActive = false,
    required this.error,
  });

  const FieldState.initial({required T value, bool? isActive})
    : this(value: value, isActive: isActive ?? true, error: '');

  FieldState<T> copyWith({T? value, bool? isActive, String? error}) {
    return FieldState(
      value: value ?? this.value,
      isActive: isActive ?? this.isActive,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [value, error];
}

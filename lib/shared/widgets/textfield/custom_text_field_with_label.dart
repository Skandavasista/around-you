import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ignore: must_be_immutable
class CustomTextFieldWithLabel extends StatefulWidget {
  /// This variable is used to show title if text field has [focus] or [isFilled]
  /// then title will be shown outside the text field else it will be shown as hint text
  final String? title;
  final String? helperText;

  final String? prefixText;

  ///use this to secure the text field
  final bool isSecure;

  ///this will hold max length for characters in text field
  final int? maxLength;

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

  /// Minimum number of lines to display (field expands from this up to [maxLines]).
  final int? minLines;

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

  String? errorText;

  final TextInputAction? textInputAction;

  final Widget? prefix;

  final double? minPrefixWidth;

  final bool? wantFocusValidation;

  final bool? isRequired;

  final Text? characterLimit;

  final BoxConstraints? suffixIconConstraints;

  ///Use this variable to change disabled field color
  final Color? disableFillColor;

  final TextStyle? hintTextStyle;
  final FloatingLabelBehavior? floatingLabelBehavior;
  final EdgeInsetsGeometry? contentPadding;
  final TextStyle? controllerTextStyle;
  final TextStyle? titleTextStyle;
  final double? borderRadius;
  final Color? fillcolor;

  CustomTextFieldWithLabel({
    super.key,
    this.title,
    this.helperText,
    this.prefixText,
    this.isSecure = false,
    // this.maxLength = MAX_LENGTH,
    this.maxLength,
    this.hint,
    this.inputType,
    this.initValue = '',
    this.suffix,
    this.prefixIconPath,
    required this.controller,
    this.validator,
    this.onChanged,
    this.onSaved,
    this.inputFormatters,
    this.maxLines,
    this.minLines,
    this.isEnabled = true,
    this.suffixIconScale = 1,
    this.inputInformation,
    this.textCapitalization,
    this.dynamicKeyboardText,
    this.wantCopyIcon,
    this.onCopyTapped,
    this.readOnly,
    this.disableBorder,
    this.errorText,
    this.textInputAction,
    this.prefix,
    this.minPrefixWidth,
    this.wantFocusValidation,
    this.isRequired,
    this.characterLimit,
    this.suffixIconConstraints,
    this.disableFillColor,
    this.hintTextStyle,
    this.floatingLabelBehavior,
    this.contentPadding,
    this.controllerTextStyle,
    this.titleTextStyle,
    this.borderRadius,
    this.fillcolor,
  });

  @override
  // ignore: library_private_types_in_public_api
  _CustomTextFieldWithLabelState createState() =>
      _CustomTextFieldWithLabelState();
}

class _CustomTextFieldWithLabelState extends State<CustomTextFieldWithLabel> {
  final FocusNode _focusNode = FocusNode();
  final FocusNode _focusNodeKeyboard = FocusNode();
  // final theme = App.theme;

  double borderSize = 1;
  late Color normalColor;
  late Color errorColor;
  late Color labelColor;
  BoxBorder? border = Border.all(color: AppColors.neutral08);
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
    normalColor = AppColors.neutral01;
    errorColor = AppColors.semantic01;
    labelColor = AppColors.background;
    mainColor = AppColors.black;

    textCapitalization = widget.textCapitalization;
    if (widget.initValue?.isNotEmpty == true) {
      widget.controller.text = widget.initValue ?? '';
    }
    inputType = widget.inputType ?? TextInputType.text;
    if (widget.errorText?.isNotEmpty == true) {
      errorText = widget.errorText;
    } else {
      errorText = null;
    }
    inputHasError = errorText != null ? true : false;
    _focusNode.addListener(() {
      checkFieldState();
    });
    checkFieldState();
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
    checkFieldState();
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.title?.isNotEmpty == true)
          Row(
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 8.heightMultiplier),
                child: Row(
                  children: [
                    RichText(
                      text: TextSpan(
                        text: widget.title ?? '',
                        style:
                            widget.titleTextStyle ?? CustomTextStyle.body1M(),
                        children: [
                          if (widget.isRequired == true)
                            const TextSpan(text: '*'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        Focus(
          focusNode: _focusNode,
          child: TextFormField(
            readOnly: widget.readOnly ?? false,
            validator: widget.validator,
            onFieldSubmitted: (va) {
              if (widget.textInputAction != TextInputAction.done) {
                FocusScope.of(context).nextFocus();
              }
            },
            textInputAction: widget.textInputAction ?? TextInputAction.next,
            textCapitalization: textCapitalization ?? TextCapitalization.none,
            enabled: widget.isEnabled,
            controller: widget.controller,
            focusNode: _focusNodeKeyboard,
            autocorrect: false,
            obscureText: widget.isSecure,
            keyboardType: inputType,
            cursorColor: isDark ? AppColors.neutral09 : AppColors.black,
            style:
                widget.controllerTextStyle ??
                CustomTextStyle.body2R().copyWith(color: AppColors.black),
            maxLength: widget.maxLength,
            inputFormatters: widget.inputFormatters,
            minLines: widget.minLines,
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
              alignLabelWithHint: false,
              suffixIconConstraints:
                  widget.suffixIconConstraints ??
                  BoxConstraints(
                    minHeight: 24.heightMultiplier,
                    minWidth: 24.widthMultiplier,
                  ),
              errorText: widget.errorText?.isNotEmpty == true ? '' : null,
              errorStyle: const TextStyle(height: 0),
              errorMaxLines: 1,
              prefixIconConstraints:
                  widget.minPrefixWidth == null
                      ? null
                      : BoxConstraints(maxWidth: widget.minPrefixWidth!),
              prefixIcon: widget.prefix,
              filled: true,
              prefix:
                  ((widget.prefixIconPath != null && _focusNode.hasFocus) ||
                          (widget.prefixIconPath != null &&
                              widget.controller.text.isNotEmpty == true))
                      ? Transform.scale(
                        scale: 1.6,
                        child: Container(
                          margin: EdgeInsets.only(
                            left: 2.widthMultiplier,
                            right: 6.widthMultiplier,
                          ),
                          child: ImageLoader.assetSvg(
                            widget.prefixIconPath ?? '',
                            // color: AppColors.chineseBlack.withOpacity(0.3),
                            width: 12.widthMultiplier,
                            height: 12.heightMultiplier,
                          ),
                        ),
                      )
                      : null,
              fillColor:
                  (widget.isEnabled == false || widget.readOnly == true)
                      ? (widget.disableFillColor ?? AppColors.neutral08)
                      : widget.fillcolor ??
                          AppColors.neutral11.withOpacity(0.5),
              counterText: widget.maxLength != null ? null : '',
              helperText: widget.helperText,
              prefixText: widget.prefixText,
              helperStyle: widget.hintTextStyle,
              prefixStyle: CustomTextStyle.body2R().copyWith(
                color: AppColors.black,
              ),
              hintText: widget.hint,
              hintStyle:
                  widget.hintTextStyle ??
                  CustomTextStyle.body2R().copyWith(color: AppColors.black),
              // label: RichText(
              //   text: TextSpan(
              //     children: [
              //       TextSpan(
              //         text: widget.hint,
              //         style:
              //             widget.hintTextStyle ??
              //             CustomTextStyle.body2R().copyWith(
              //               color: AppColors.black,
              //             ),
              //       ),
              //       if (widget.isRequired ?? false)
              //         TextSpan(
              //           text: '*',
              //           style: CustomTextStyle.body2R().copyWith(
              //             color: AppColors.semantic01,
              //           ),
              //         ),
              //     ],
              //   ),
              // ),
              suffixIcon: widget.suffix,
              floatingLabelBehavior:
                  widget.floatingLabelBehavior ?? FloatingLabelBehavior.auto,
              floatingLabelAlignment: FloatingLabelAlignment.start,
              disabledBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      widget.disableBorder == true
                          ? isDark
                              ? AppColors.neutral07
                              : Colors.transparent
                          : AppColors
                              .neutral06, //theme.colors.onPrimary.shade500,
                  width: 1.widthMultiplier,
                ),
                borderRadius: BorderRadius.circular(
                  widget.borderRadius ?? 8.radiusMultiplier,
                ),
              ),
              contentPadding:
                  widget.contentPadding ??
                  EdgeInsets.symmetric(
                    vertical: 12.heightMultiplier,
                    horizontal: 12.widthMultiplier,
                  ),
              border: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      widget.disableBorder == true
                          ? isDark
                              ? AppColors.neutral07
                              : Colors.transparent
                          : AppColors
                              .neutral01, //theme.colors.onPrimary.shade500,
                  width: 1.widthMultiplier,
                ),
                borderRadius: BorderRadius.circular(
                  widget.borderRadius ?? 8.radiusMultiplier,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      widget.disableBorder == true
                          ? isDark
                              ? AppColors.neutral07
                              : Colors.transparent
                          : AppColors.primary01, // theme.colors.primary,
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(
                  widget.borderRadius ?? 8.radiusMultiplier,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  width: 1,
                  color:
                      widget.disableBorder == true
                          ? isDark
                              ? AppColors.neutral07
                              : Colors.transparent
                          : AppColors.semantic01, //theme.colors.error,
                ),
                borderRadius: BorderRadius.circular(
                  widget.borderRadius ?? 8.radiusMultiplier,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      widget.disableBorder == true
                          ? isDark
                              ? AppColors.neutral07
                              : Colors.transparent
                          : AppColors
                              .neutral01, //  theme.colors.onPrimary.shade500,
                  width: 1.widthMultiplier,
                ),
                borderRadius: BorderRadius.circular(
                  widget.borderRadius ?? 8.radiusMultiplier,
                ),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  width: 1.widthMultiplier,
                  color:
                      widget.disableBorder == true
                          ? isDark
                              ? AppColors.neutral07
                              : Colors.transparent
                          : AppColors.semantic01, // theme.colors.error,
                ),
                borderRadius: BorderRadius.circular(
                  widget.borderRadius ?? 8.radiusMultiplier,
                ),
              ),
            ),
          ),
        ),
        if ((errorText != null && errorText?.isNotEmpty == true))
          Padding(
            padding: EdgeInsets.only(top: 8.heightMultiplier),
            child: Text(
              errorText ?? '',
              style: CustomTextStyle.body3R().copyWith(
                color: AppColors.semantic01, //theme.colors.error,
              ),
            ),
          ),
        if ((errorText?.isEmpty == true || errorText == null) &&
            (widget.inputInformation != null &&
                widget.inputInformation?.isNotEmpty == true) &&
            _focusNode.hasFocus == true)
          Padding(
            padding: EdgeInsets.only(top: 6.heightMultiplier),
            child: Text(widget.inputInformation ?? ''),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void checkFieldState() {
    if (inputHasError == true) {
      mainColor = errorColor;
      border = Border.all(color: errorColor);
      labelColor = errorColor;
      setState(() {});
    } else if (_focusNode.hasFocus && inputHasError == false) {
      mainColor = normalColor;
      border = Border.all(color: mainColor);
      labelColor = AppColors.primary01; //  theme.colors.primary;
      setState(() {});
    } else {
      border = Border.all(
        color: AppColors.neutral09,
      ); // theme.colors.onPrimary.shade500);
      labelColor = AppColors.neutral09;
      // theme.colors.onPrimary.shade700;
      setState(() {});
    }
  }
}

class FieldState<T> {
  final T value;
  final bool isActive;
  final String error;
  final String? selectedUnit;

  FieldState({
    required this.value,
    this.isActive = false,
    required this.error,
    this.selectedUnit,
  });

  FieldState.initial({required T value, bool? isActive, String? unit})
    : this(
        value: value,
        isActive: isActive ?? true,
        error: '',
        selectedUnit: unit,
      );

  FieldState<T> copyWith({
    T? value,
    bool? isActive,
    String? error,
    String? selectedUnit,
  }) {
    return FieldState(
      value: value ?? this.value,
      isActive: isActive ?? this.isActive,
      error: error ?? this.error,
      selectedUnit: selectedUnit ?? this.selectedUnit,
    );
  }
}

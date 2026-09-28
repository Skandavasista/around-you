import 'package:around_you/constants/image_path.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/home/screen/widget/blogger_pops.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/shared/widgets/date_range_popup/domain/date_range_popup_cubit.dart';
import 'package:around_you/shared/widgets/date_range_popup/presentation/date_range.dart';
import 'package:around_you/shared/widgets/dialog/app_dialog.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';

class CustomRangeSliders extends StatefulWidget {
  final bool isTraveledMode;
  const CustomRangeSliders({super.key, required this.isTraveledMode});

  @override
  State<CustomRangeSliders> createState() => _CustomRangeSlidersState();
}

class _CustomRangeSlidersState extends State<CustomRangeSliders> {
  @override
  Widget build(BuildContext context) {
    HomeCubit homeCubit = context.read<HomeCubit>();
    final isDark =
        widget.isTraveledMode ? widget.isTraveledMode : context.isDarkMode;
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) {
        double _currentValue = state.distanceRange.toDouble();
        return Container(
          padding: EdgeInsets.symmetric(
            vertical: 16.widthMultiplier,
            horizontal: 20.widthMultiplier,
          ),

          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: AppColors.neutral07,
                blurRadius: 2,
                spreadRadius: 2,
              ),
            ],
            color: isDark ? Colors.black : AppColors.neutral09,
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.only(left: 6.widthMultiplier),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Range",
                          style: CustomTextStyle.outfitBold().copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 20,
                            color:
                                isDark
                                    ? AppColors.neutral09
                                    : AppColors.neutral01,
                          ),
                        ),
                        8.toVerticalSizedBox,
                        Text(
                          "Upto ${_currentValue.toInt().toString()} kilometers away",
                          style: CustomTextStyle.body2M(
                            color: Color(0xff616161),
                          ).copyWith(
                            fontWeight: FontWeight.w500,
                            fontSize: 12.textMultiplier,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 60.widthMultiplier,
                      height: 44.widthMultiplier,
                      padding: EdgeInsets.all(8.widthMultiplier),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.neutral06,
                          width: 0.8,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          _currentValue.toInt().toString(),
                          style: CustomTextStyle.outfitBold().copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 28.textMultiplier,
                            color: AppColors.primary01,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              12.toVerticalSizedBox,
              CustomRangeSlider(
                value: _currentValue,
                min: 0,
                max: 20,
                activeColor: AppColors.primary01,
                inactiveColor: AppColors.neutral05,
                onChanged: (value) {
                  setState(() {
                    _currentValue = value;
                  });
                  context.read<HomeCubit>().onDistanceRangeChanged(
                    value.toInt(),
                  );
                },
              ),
              12.toVerticalSizedBox,
              // Custom scale labels
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildScaleLabel('0', isDark),

                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.widthMultiplier,
                      ),
                      child: _buildScaleLabel('5', isDark),
                    ),
                    _buildScaleLabel('10', isDark),
                    _buildScaleLabel('15', isDark),
                    _buildScaleLabel('20', isDark),
                  ],
                ),
              ),
              16.toVerticalSizedBox,
              if (state.secondaryUserType == UserType.organization)
                if (state.categoryIndex == 6) ...[
                  16.toVerticalSizedBox,
                  Padding(
                    padding: EdgeInsets.only(left: 4.widthMultiplier),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Property Status",
                        style: CustomTextStyle.outfitBold().copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color:
                              isDark
                                  ? AppColors.neutral09
                                  : AppColors.neutral01,
                        ),
                      ),
                    ),
                  ),
                  12.toVerticalSizedBox,
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 4.widthMultiplier,
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _propertyStatusChip(
                            context,
                            isDark,
                            label: "All",
                            index: 0,
                            selectedIndex: state.propertyStatusIndex,
                            onTap: () {
                              context.read<HomeCubit>().onPropertyStatusChanged(
                                0,
                              );
                            },
                          ),
                          8.toHorizontalSizedBox,
                          _propertyStatusChip(
                            context,
                            isDark,
                            label: "Available",
                            index: 1,
                            selectedIndex: state.propertyStatusIndex,
                            onTap: () {
                              context.read<HomeCubit>().onPropertyStatusChanged(
                                1,
                              );
                            },
                          ),
                          8.toHorizontalSizedBox,
                          _propertyStatusChip(
                            context,
                            isDark,
                            label: "Rented",
                            index: 2,
                            selectedIndex: state.propertyStatusIndex,
                            onTap: () {
                              context.read<HomeCubit>().onPropertyStatusChanged(
                                2,
                              );
                            },
                          ),
                          8.toHorizontalSizedBox,
                          _propertyStatusChip(
                            context,
                            isDark,
                            label: "Sold",
                            index: 3,
                            selectedIndex: state.propertyStatusIndex,
                            onTap: () {
                              context.read<HomeCubit>().onPropertyStatusChanged(
                                3,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 4.widthMultiplier,
                    ),
                    child: CustomButtonWidget(
                      props: CustomButtonPropsModel(
                        height: 50.widthMultiplier,
                        text: '',
                        onPressed: () {
                          // if (state.selectedDateRange?.isEmpty == true ||
                          //     state.selectedDateRange == null) {
                          final cubit = context.read<DateRangeCubit>();
                          DateRangePopup.show(
                            cubit: cubit,
                            context: context,
                            isFormOrganizationScreen: false,
                            selectedDate: PickerDateRange(
                              _tryParseDate(state.selectedDateRange),
                              null,
                            ),
                            onCancel: () {
                              homeCubit.onSelectedDate('');
                            },
                            onPressed: (value) {
                              homeCubit.onSelectedDate(value);
                            },
                          ).then((value) {});
                          // }
                        },
                        buttonSize: ButtonSize.large,
                        buttonType: ButtonType.primary,
                        color: Color(0XFF005610),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 4.widthMultiplier,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    "offers/events Timeline",
                                    style: CustomTextStyle.body2B(
                                      color: AppColors.neutral09,
                                    ),
                                  ),
                                  12.toHorizontalSizedBox,
                                  ImageLoader.assetSvg(ImagePath.calendar),
                                ],
                              ),
                              if (state.selectedDateRange?.isEmpty == true ||
                                  state.selectedDateRange == null) ...[
                                ImageLoader.asset(
                                  ImagePath.arrowss,
                                  width: 24.widthMultiplier,
                                  height: 24.heightMultiplier,
                                ),
                              ] else ...[
                                AppClickable(
                                  onPressed: () {
                                    homeCubit.onSelectedDate('');
                                  },
                                  child: Icon(
                                    Icons.close,
                                    size: 24.widthMultiplier,
                                    color: AppColors.neutral09,
                                  ),
                                ),
                                // Container(
                                //   padding: EdgeInsets.all(4.widthMultiplier),
                                //   decoration: BoxDecoration(
                                //     color: AppColors.neutral09,
                                //     borderRadius: BorderRadius.circular(
                                //       8.widthMultiplier,
                                //     ),
                                //   ),
                                //   child: Text(
                                //     state.selectedDateRange?.replaceAll(
                                //           'T00:00:00+05:30',
                                //           '',
                                //         ) ??
                                //         '',
                                //   ),
                                // ),
                                // 4.toHorizontalSizedBox,
                                // Container(
                                //   padding: EdgeInsets.symmetric(
                                //     vertical: 4.widthMultiplier,
                                //     horizontal: 8.widthMultiplier,
                                //   ),
                                //   decoration: BoxDecoration(
                                //     color: AppColors.neutral09,
                                //     borderRadius: BorderRadius.circular(
                                //       8.widthMultiplier,
                                //     ),
                                //   ),
                                //   child: Text("Clear"),
                                // ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              if (state.secondaryUserType == UserType.blogger) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Show posts only from followed bloggers",
                      style: CustomTextStyle.body3M(
                        color:
                            isDark ? AppColors.neutral09 : AppColors.neutral01,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: state.onlyFollowedBlogger,
                        onChanged: (value) {
                          context.read<HomeCubit>().onlyFollowedBlogger(value);
                        },
                        inactiveThumbColor: AppColors.neutral09,
                        inactiveTrackColor: AppColors.neutral11,
                        activeColor: AppColors.primary01,
                        activeTrackColor: AppColors.primary01,
                        thumbColor: WidgetStateProperty.resolveWith<Color>((
                          states,
                        ) {
                          if (states.contains(WidgetState.selected)) {
                            return AppColors.neutral09;
                          }
                          return Colors.grey;
                        }),
                        trackOutlineColor:
                            WidgetStateProperty.resolveWith<Color?>((
                              Set<WidgetState> states,
                            ) {
                              if (states.contains(WidgetState.selected)) {
                                return Colors.transparent;
                              }
                              return Colors.transparent;
                            }),
                      ),
                    ),
                  ],
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Show Most Blogged Spot",
                      style: CustomTextStyle.body3M(
                        color:
                            isDark ? AppColors.neutral09 : AppColors.neutral01,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: state.mostBloggedSpot,
                        onChanged: (value) {
                          if (state.categoryIndex == 0) {
                            showDialog(
                              context: context,
                              builder:
                                  (context) => AppDialog(
                                    width: 300.widthMultiplier,
                                    backgroundColor:
                                        isDark
                                            ? AppColors.neutral01
                                            : AppColors.neutral09,
                                    titleSuffix: Text(
                                      "Select Category",
                                      style: CustomTextStyle.body1M(
                                        color:
                                            isDark
                                                ? AppColors.neutral09
                                                : AppColors.neutral01,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12.widthMultiplier,
                                        vertical: 10.heightMultiplier,
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            "Please select any other post category to view most blogged spots.",
                                            style: CustomTextStyle.body2R(
                                              color:
                                                  isDark
                                                      ? AppColors.neutral09
                                                      : AppColors.neutral01,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                            );
                          } else {
                            context.read<HomeCubit>().onMostBloggedSpotChanged(
                              value,
                            );
                            if (value) {
                              NearByBloggerPopUp.show(context: context);
                            }
                          }
                        },
                        inactiveThumbColor: AppColors.neutral09,
                        inactiveTrackColor: AppColors.neutral11,
                        activeColor: AppColors.primary01,
                        activeTrackColor: AppColors.primary01,
                        thumbColor: WidgetStateProperty.resolveWith<Color>((
                          states,
                        ) {
                          if (states.contains(WidgetState.selected)) {
                            return AppColors.neutral09;
                          }
                          return Colors.grey;
                        }),
                        trackOutlineColor:
                            WidgetStateProperty.resolveWith<Color?>((
                              Set<WidgetState> states,
                            ) {
                              if (states.contains(WidgetState.selected)) {
                                return Colors.transparent;
                              }
                              return Colors.transparent;
                            }),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  DateTime? _tryParseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      return DateTime.parse(value).toLocal();
    } catch (_) {
      // fallback if T and timezone are stripped
      try {
        return DateFormat('yyyy-MM-dd').parse(value);
      } catch (_) {
        return null;
      }
    }
  }

  Widget _buildScaleLabel(String text, bool isTraveledMode) {
    return Text(
      text,
      style: CustomTextStyle.outfitBold().copyWith(
        fontWeight: FontWeight.w800,
        fontSize: 16,
        color: isTraveledMode ? AppColors.neutral09 : AppColors.primary01,
      ),
    );
  }

  Widget _propertyStatusChip(
    BuildContext context,
    bool isDark, {
    required String label,
    required int index,
    required int selectedIndex,
    required VoidCallback onTap,
  }) {
    final isSelected = index == selectedIndex;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 17.widthMultiplier,
          vertical: 8.heightMultiplier,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.neutral03 : AppColors.neutral08,
          borderRadius: BorderRadius.circular(8.radiusMultiplier),
          border: Border.all(
            width: isSelected ? 1 : 0.8,
            color:
                isSelected
                    ? AppColors.primary01
                    : (isDark ? AppColors.neutral07 : AppColors.neutral05),
          ),
        ),
        child: Text(
          label,
          style: CustomTextStyle.body3M(
            color: isDark ? AppColors.neutral09 : AppColors.neutral01,
          ),
        ),
      ),
    );
  }
}

class CustomRangeSlider extends StatefulWidget {
  final double min;
  final double max;
  final double value;
  final ValueChanged<double>? onChanged;
  final Color activeColor;
  final Color inactiveColor;
  final Color thumbColor;
  final double height;

  const CustomRangeSlider({
    Key? key,
    this.min = 0.0,
    this.max = 20.0,
    required this.value,
    this.onChanged,
    this.activeColor = const Color(0xFF2E7D32),
    this.inactiveColor = const Color(0xFFE0E0E0),
    this.thumbColor = const Color(0xFF2E7D32),
    this.height = 6.0,
  }) : super(key: key);

  @override
  State<CustomRangeSlider> createState() => _CustomRangeSliderState();
}

class _CustomRangeSliderState extends State<CustomRangeSlider> {
  bool _isDragging = false;
  ui.Image? _appIcon;

  @override
  void initState() {
    super.initState();
    _loadAppIcon();
  }

  Future<void> _loadAppIcon() async {
    try {
      // Replace 'ImagePath.logo' with your actual asset path
      final ByteData data = await rootBundle.load(
        'assets/images/logo.png',
      ); // Update this path
      final Uint8List bytes = data.buffer.asUint8List();
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo frameInfo = await codec.getNextFrame();

      if (mounted) {
        setState(() {
          _appIcon = frameInfo.image;
        });
      }
    } catch (e) {
      print('Error loading app icon: $e');
      // Fallback to default icon if loading fails
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 20,
      child: GestureDetector(
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        onTapUp: _onTapUp,
        child: CustomPaint(
          painter: SliderPainter(
            value: widget.value,
            min: widget.min,
            max: widget.max,
            activeColor: widget.activeColor,
            inactiveColor: widget.inactiveColor,
            thumbColor: widget.thumbColor,
            trackHeight: widget.height,
            isDragging: _isDragging,
            appIcon: _appIcon,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _isDragging = true;
    });
    _updateValue(details.localPosition);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _updateValue(details.localPosition);
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() {
      _isDragging = false;
    });
  }

  void _onTapUp(TapUpDetails details) {
    _updateValue(details.localPosition);
  }

  void _updateValue(Offset localPosition) {
    if (widget.onChanged == null) return;

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final double width = renderBox.size.width;
    const double padding = 20.0; // Padding on sides for thumb

    double progress = (localPosition.dx - padding) / (width - 2 * padding);
    progress = progress.clamp(0.0, 1.0);

    double newValue = widget.min + (widget.max - widget.min) * progress;
    newValue = newValue.clamp(widget.min, widget.max);

    // Round to nearest integer for discrete values
    newValue = newValue.roundToDouble();

    widget.onChanged!(newValue);
  }
}

class SliderPainter extends CustomPainter {
  final double value;
  final double min;
  final double max;
  final Color activeColor;
  final Color inactiveColor;
  final Color thumbColor;
  final double trackHeight;
  final bool isDragging;
  final ui.Image? appIcon;

  SliderPainter({
    required this.value,
    required this.min,
    required this.max,
    required this.activeColor,
    required this.inactiveColor,
    required this.thumbColor,
    required this.trackHeight,
    required this.isDragging,
    this.appIcon,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double padding = 12.0;
    final double trackWidth = size.width - 2 * padding;
    final double trackY = size.height / 1.4;

    // Calculate progress
    final double progress = (value - min) / (max - min);
    final double thumbX = padding + trackWidth * progress;

    // Paint track shadow - more prominent
    final Paint trackShadowPaint =
        Paint()
          ..color = Colors.black.withOpacity(0.2)
          ..strokeWidth = trackHeight + 2
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawLine(
      Offset(padding, trackY + 3),
      Offset(padding + trackWidth, trackY + 3),
      trackShadowPaint,
    );

    // Paint inactive track with inner shadow effect
    final Paint inactiveTrackShadowPaint =
        Paint()
          ..color = Color(0xFF969696)
          ..strokeWidth = trackHeight - 1;

    canvas.drawLine(
      Offset(padding, trackY + 1),
      Offset(padding + trackWidth, trackY + 1),
      inactiveTrackShadowPaint,
    );

    // Paint inactive track
    final Paint inactiveTrackPaint =
        Paint()
          ..color = inactiveColor
          ..strokeWidth = trackHeight;

    canvas.drawLine(
      Offset(padding, trackY),
      Offset(padding + trackWidth, trackY),
      inactiveTrackPaint,
    );

    // Paint active track shadow - deeper green shadow
    final Paint activeTrackShadowPaint =
        Paint()
          ..color = Color(0xFF969696)
          ..strokeWidth = trackHeight + 1
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

    canvas.drawLine(
      Offset(padding, trackY + 2),
      Offset(thumbX, trackY + 2),
      activeTrackShadowPaint,
    );

    // Paint active track
    final Paint activeTrackPaint =
        Paint()
          ..color = activeColor
          ..strokeWidth = trackHeight;

    canvas.drawLine(
      Offset(padding, trackY),
      Offset(thumbX, trackY),
      activeTrackPaint,
    );

    // Paint tick marks
    _paintTickMarks(canvas, size, padding, trackWidth, trackY);

    // Paint thumb with AV logo
    _paintThumb(canvas, thumbX, trackY);
  }

  void _paintTickMarks(
    Canvas canvas,
    Size size,
    double padding,
    double trackWidth,
    double trackY,
  ) {
    final Paint tickPaint =
        Paint()
          ..color = activeColor
          ..strokeWidth = 3.0;
    // ..strokeCap = StrokeCap.round;

    // Draw tick marks at 0, 5, 10, 15, 20
    for (int i = 0; i <= 4; i++) {
      double tickValue = i * 5.0;
      double tickProgress = (tickValue - min) / (max - min);
      double tickX = padding + trackWidth * tickProgress;

      canvas.drawLine(
        Offset(tickX, trackY - trackHeight - 6),
        Offset(tickX, trackY + trackHeight + 6),
        tickPaint,
      );
    }
  }

  void _paintThumb(Canvas canvas, double thumbX, double thumbY) {
    double thumbRadius = isDragging ? 18 : 18;

    // Paint app icon filling the entire thumb circle
    _paintAppIcon(canvas, thumbX, thumbY, thumbRadius);
  }

  void _paintAppIcon(
    Canvas canvas,
    double centerX,
    double centerY,
    double radius,
  ) {
    if (appIcon != null) {
      // Create a circular clip to contain the logo within the thumb circle
      canvas.save();
      canvas.clipPath(
        Path()..addOval(
          Rect.fromCircle(center: Offset(centerX, centerY), radius: radius),
        ),
      );

      // Draw the app icon filling the entire circle
      final Rect srcRect = Rect.fromLTWH(
        0,
        0,
        appIcon!.width.toDouble(),
        appIcon!.height.toDouble(),
      );

      final Rect dstRect = Rect.fromCenter(
        center: Offset(centerX, centerY),
        width: radius * 2,
        height: radius * 2,
      );

      // Draw the app icon
      canvas.drawImageRect(
        appIcon!,
        srcRect,
        dstRect,
        Paint()..filterQuality = FilterQuality.high,
      );

      canvas.restore();
    } else {
      // Fallback: simple colored circle while loading
      final Paint thumbBgPaint = Paint()..color = const Color(0xFF1B5E20);

      canvas.drawCircle(Offset(centerX, centerY), radius, thumbBgPaint);
    }
  }

  @override
  bool shouldRepaint(SliderPainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.isDragging != isDragging ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor ||
        oldDelegate.thumbColor != thumbColor ||
        oldDelegate.appIcon != appIcon;
  }
}

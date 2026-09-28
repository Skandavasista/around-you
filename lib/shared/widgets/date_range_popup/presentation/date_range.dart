import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/date_range_popup/domain/date_range_popup_cubit.dart';
import 'package:around_you/shared/widgets/date_range_popup/domain/date_range_popup_state.dart';
import 'package:around_you/shared/widgets/dialog/app_dialog.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';

class DateRangePopup extends StatefulWidget {
  final bool? isSingleSelect;
  final BuildContext parentContext;
  final PickerDateRange? selectedDate;
  final bool isFormOrganizationScreen;
  /// Earliest selectable day. Null (the default) allows any date, which is
  /// what the home-screen date filter needs. Create-post passes today so an
  /// offer cannot be scheduled to have started in the past.
  final DateTime? minDate;

  final Function(String)? onPressed;
  final Function()? onCancel;

  const DateRangePopup({
    super.key,
    required this.parentContext,
    this.isSingleSelect,
    this.selectedDate,
    required this.isFormOrganizationScreen,
    this.minDate,
    this.onPressed,
    this.onCancel,
  });

  static Future<PickerDateRange?> show({
    required BuildContext context,
    required DateRangeCubit cubit,
    bool? isSingleSelect,
    PickerDateRange? selectedDate,
    required bool isFormOrganizationScreen,
    DateTime? minDate,
    Function(String)? onPressed,
    Function()? onCancel,
  }) async {
    await showDialog(
      context: context,
      builder:
          (innerProvider) => BlocProvider.value(
            value: cubit,
            child: DateRangePopup(
              minDate: minDate,
              parentContext: context,
              isSingleSelect: isSingleSelect,
              selectedDate: selectedDate,
              isFormOrganizationScreen: isFormOrganizationScreen,
              onPressed: onPressed,
              onCancel: onCancel,
            ),
          ),
    );
    return cubit.getSelectedDate();
  }

  @override
  State<DateRangePopup> createState() => _DateRangePopupState();
}

class _DateRangePopupState extends State<DateRangePopup> {
  String selectedDate = "";

  @override
  void initState() {
    super.initState();

    final initialDate = widget.selectedDate?.startDate;
    if (initialDate != null) {
      selectedDate = '${initialDate.toYYYMMDD}T00:00:00+05:30';
    } else {
      final cubitDate =
          context.read<DateRangeCubit>().state.selectedDateRange?.startDate;
      if (cubitDate != null) {
        selectedDate = '${cubitDate.toYYYMMDD}T00:00:00+05:30';
      } else {
        selectedDate = '${DateTime.now().toYYYMMDD}T00:00:00+05:30';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.widthMultiplier),
      child: AppDialog(
        width: 494.widthMultiplier,
        height: 380.heightMultiplier,
        hideHider: true,
        showDivider: false,
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
        titlePadding: EdgeInsets.symmetric(
          horizontal: 40.widthMultiplier,
          vertical: 24.heightMultiplier,
        ),
        dialogTitle: "Select Date",
        titleStyle: CustomTextStyle.heading4M(),
        child: BlocBuilder<DateRangeCubit, DateRangeState>(
          builder: (context, state) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                20.toVerticalSizedBox,
                SizedBox(
                  height: 300.heightMultiplier,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.radiusMultiplier),
                    child: SfDateRangePicker(
                      // Changed to initialSelectedDate for single selection
                      backgroundColor:
                          isDark ? AppColors.neutral01 : AppColors.neutral09,
                      initialSelectedDate:
                          widget.selectedDate?.startDate ??
                          state.selectedDateRange?.startDate,
                      // backgroundColor: AppColors.neutral09,
                      minDate: widget.minDate,
                      allowViewNavigation: false,
                      view: DateRangePickerView.month,
                      // Changed to single selection
                      selectionMode: DateRangePickerSelectionMode.single,
                      showActionButtons: false, // Hide built-in buttons
                      selectionColor: AppColors.primary01,
                      todayHighlightColor: AppColors.primary01,
                      monthViewSettings: DateRangePickerMonthViewSettings(
                        dayFormat: 'EE',
                        viewHeaderStyle: DateRangePickerViewHeaderStyle(
                          textStyle: CustomTextStyle.body2B(
                            color: AppColors.primary01,
                          ),
                        ),
                      ),
                      headerStyle: DateRangePickerHeaderStyle(
                        textAlign: TextAlign.center,
                        backgroundColor:
                            isDark ? AppColors.neutral01 : AppColors.neutral09,
                      ),
                      monthCellStyle: DateRangePickerMonthCellStyle(
                        textStyle: CustomTextStyle.body4R().copyWith(
                          color: AppColors.neutral04,
                        ),
                      ),
                      selectionTextStyle: CustomTextStyle.body4M().copyWith(
                        color: AppColors.neutral09,
                      ),
                      rangeTextStyle: CustomTextStyle.body4M().copyWith(
                        color: AppColors.neutral02,
                      ),
                      onSelectionChanged: (args) {
                        if (args.value is DateTime) {
                          final DateTime selectedDateTime =
                              args.value as DateTime;

                          final String isoDate =
                              '${selectedDateTime.toYYYMMDD}T00:00:00+05:30';
                          setState(() {
                            selectedDate = isoDate;
                          });
                        }
                      },
                    ),
                  ),
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onCancel?.call();
                      },
                      child: Text("Cancel", style: CustomTextStyle.body2M()),
                    ),
                    SizedBox(width: 20),
                    GestureDetector(
                      onTap: () {
                        if (widget.isFormOrganizationScreen) {
                          context
                              .read<HomeCubit>()
                              .getTravelModeOrganizationPost(
                                selectedDate: selectedDate,
                              );
                        } else {
                          widget.onPressed?.call(selectedDate);
                        }

                        AppRoutes.appRouter.pop();
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          vertical: 8.heightMultiplier,
                          horizontal: 24.widthMultiplier,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary01,
                          borderRadius: BorderRadius.circular(
                            4.radiusMultiplier,
                          ),
                        ),
                        child: Text(
                          "Done",
                          style: CustomTextStyle.body2M(
                            color: AppColors.neutral09,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

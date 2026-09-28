import 'package:around_you/shared/widgets/date_range_popup/domain/date_range_popup_state.dart';
import 'package:around_you/utils/app_debouncer.dart';
import 'package:bloc/bloc.dart';

import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';

class DateRangeCubit extends Cubit<DateRangeState> {
  DateRangeCubit() : super(DateRangeState.init()) {
    _deBouncer = AppDeBouncer(delay: const Duration(milliseconds: 800));
  }

  final TextEditingController searchController = TextEditingController();

  late AppDeBouncer _deBouncer;

  void onSearchTextChanged() {
    _deBouncer.call(() {});
  }

  PickerDateRange? getSelectedDate() {
    return state.selectedDateRange;
  }

  void selectedDate(PickerDateRange selectedDate) {
    emit(state.copyWith(selectedDateRange: selectedDate));
  }
}

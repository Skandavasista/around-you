import 'package:equatable/equatable.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';

class DateRangeState extends Equatable {
  final PickerDateRange? selectedDateRange;

  const DateRangeState({
    required this.selectedDateRange,
  });

  @override
  List<Object?> get props => [
        selectedDateRange,
      ];

  DateRangeState.init()
      : this(
          selectedDateRange: null,
        );

  DateRangeState copyWith({
    PickerDateRange? selectedDateRange,
  }) {
    return DateRangeState(
      selectedDateRange: selectedDateRange ?? this.selectedDateRange,
    );
  }
}

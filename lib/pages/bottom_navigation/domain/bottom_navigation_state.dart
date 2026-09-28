import 'package:equatable/equatable.dart';

class BottomNavigationState extends Equatable {
  final int selectedIndex;
  final bool isUser;
  const BottomNavigationState({
    required this.selectedIndex,
    required this.isUser,
  });

  BottomNavigationState copyWith({int? selectedIndex, bool? isUser}) {
    return BottomNavigationState(
      selectedIndex: selectedIndex ?? this.selectedIndex,
      isUser: isUser ?? this.isUser,
    );
  }

  factory BottomNavigationState.init() {
    return BottomNavigationState(selectedIndex: 0, isUser: true);
  }
  @override
  List<Object?> get props => [selectedIndex, isUser];
}

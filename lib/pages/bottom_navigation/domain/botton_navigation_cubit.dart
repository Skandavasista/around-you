import 'package:around_you/pages/bottom_navigation/domain/bottom_navigation_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BottomNavigationCubit extends Cubit<BottomNavigationState> {
  BottomNavigationCubit() : super(BottomNavigationState.init());

  PageController? _pageController;

  PageController? get pageController => _pageController;

  void setPageController(PageController controller) {
    _pageController = controller;
  }

  void setAppNavigationBarIndex(int index) async {
    // Validate index bounds
    if (index < 0 || index > 4) {
      debugPrint('Invalid navigation index: $index');
      return;
    }
    emit(state.copyWith(selectedIndex: index));
  }

  void isUser(bool user) {
    emit(state.copyWith(isUser: user));
  }

  void selectedIndex() {
    emit(state.copyWith(selectedIndex: 0));
  }

  void init() {
    emit(BottomNavigationState.init());
  }

  @override
  Future<void> close() {
    // Don't dispose PageController here as it's managed by the widget
    _pageController = null;
    return super.close();
  }
}

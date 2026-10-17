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

  /// Where AroundYouChatWebViewScreen sits in the bottom navigation stack.
  ///
  /// That stack drops the Sales & Offers and Bloggers pages for non-user
  /// accounts, so the AI page is third for a user and second for everyone
  /// else. Derived here, next to the isUser flag that decides it, rather than
  /// hardcoded at each call site where the shift is easy to miss.
  int get aroundYouAiIndex => state.isUser ? 2 : 1;

  /// Switches the bottom navigation to Around You AI.
  ///
  /// A screen pushed on top of the navigation still has to pop itself after
  /// calling this; the index alone only decides which page is underneath.
  void goToAroundYouAi() => setAppNavigationBarIndex(aroundYouAiIndex);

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

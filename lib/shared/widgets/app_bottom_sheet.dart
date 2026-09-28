import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class AppBottomSheet extends StatelessWidget {
  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final ScrollController? controller;
  final bool showTopBar;
  final bool showBottomsheetButtons;
  final String? cancelButtonText;
  final String? confirmButtonText;
  final Color? backgroundColor;
  final Color? confirmButtonColor;
  final Function? onSubmitButtonPressed;
  final VoidCallback? onCancelButtonPressed;

  const AppBottomSheet({
    super.key,
    this.child,
    this.padding,
    this.controller,
    this.showTopBar = true,
    this.showBottomsheetButtons = false,
    this.cancelButtonText,
    this.confirmButtonText,
    this.backgroundColor,
    this.confirmButtonColor,
    this.onSubmitButtonPressed,
    this.onCancelButtonPressed,
  });

  static Future<void> show({
    Widget? child,
    EdgeInsetsGeometry? padding,
    BuildContext? context,
    WidgetBuilder? builder,
    double? elevation,
    ShapeBorder? shape,
    Clip? clipBehavior,
    BoxConstraints? constraints,
    Color? barrierColor,
    bool isScrollControlled = true,
    bool useRootNavigator = false,
    bool isDismissible = true,
    bool enableDrag = true,
    bool? showDragHandle,
    bool useSafeArea = false,
    bool showTopBar = true,
    RouteSettings? routeSettings,
    Color? backgroundColor,
    AnimationController? transitionAnimationController,
    Offset? anchorPoint,
    ScrollController? controller,
    bool showBottomsheetButtons = false,
    String? cancelButtonText,
    String? confirmButtonText,
    Color? confirmButtonColor,
    VoidCallback? onSubmitButtonPressed,
    VoidCallback? onCancelButtonPressed,
  }) async {
    await AppBottomSheetExtendedRoute.openModalBottomSheet(
      context: context ?? navigatorKey.currentContext!,
      clipBehavior: clipBehavior,
      constraints: constraints,
      barrierColor: barrierColor,
      isScrollControlled: isScrollControlled,
      useRootNavigator: useRootNavigator,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      routeSettings: routeSettings,
      transitionAnimationController: transitionAnimationController,
      anchorPoint: anchorPoint,
      backgroundColor: backgroundColor ?? AppColors.neutral09,
      elevation: elevation ?? 3,
      shape:
          shape ??
          RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(16.radiusMultiplier),
              topLeft: Radius.circular(16.radiusMultiplier),
            ),
          ),
      child: AppBottomSheet(
        controller: controller,
        showTopBar: showTopBar,
        padding: padding,
        backgroundColor: backgroundColor,
        showBottomsheetButtons: showBottomsheetButtons,
        cancelButtonText: cancelButtonText,
        confirmButtonText: confirmButtonText,
        confirmButtonColor: confirmButtonColor,
        onSubmitButtonPressed: onSubmitButtonPressed,
        onCancelButtonPressed: onCancelButtonPressed,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: backgroundColor ?? AppColors.neutral09,
            borderRadius: BorderRadius.circular(16.radiusMultiplier),
          ),
          child: Column(
            children: [
              8.toVerticalSizedBox,
              if (showTopBar == true)
                Container(
                  height: 8.heightMultiplier,
                  width: 80.widthMultiplier,
                  decoration: BoxDecoration(
                    color: AppColors.neutral07,
                    borderRadius: BorderRadius.circular(16.radiusMultiplier),
                  ),
                ),
              child ?? Container(),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(16.radiusMultiplier)),
        color: backgroundColor ?? AppColors.neutral09,
      ),
      padding:
          padding ??
          EdgeInsets.only(
            left: 24.widthMultiplier,
            right: 24.widthMultiplier,
            top: 24.heightMultiplier,
          ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (child != null) child!,
          if (showBottomsheetButtons)
            Container(
              padding: EdgeInsets.symmetric(
                vertical: 24.heightMultiplier,
                horizontal: 24.widthMultiplier,
              ),
              decoration: BoxDecoration(color: AppColors.neutral09),
              child: Row(
                children: [
                  CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      onPressed: () {
                        if (onCancelButtonPressed != null) {
                          onCancelButtonPressed?.call();
                        } else {
                          AppRoutes.appRouter.pop();
                        }
                      },
                      text: cancelButtonText ?? '',
                      textStyle: CustomTextStyle.heading4M(
                        color: AppColors.secondary01,
                      ),
                      width: 150.widthMultiplier,
                      buttonSize: ButtonSize.large,
                      color: AppColors.neutral09,
                      buttonType: ButtonType.secondary,
                    ),
                  ),
                  12.toHorizontalSizedBox,
                  CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      onPressed: () {
                        AppRoutes.appRouter.pop();
                        onSubmitButtonPressed?.call();
                      },
                      text: confirmButtonText ?? '',
                      textStyle: CustomTextStyle.heading4M(
                        color:
                            confirmButtonColor != null
                                ? AppColors.neutral09
                                : AppColors.neutral01,
                      ),
                      width: 150.widthMultiplier,
                      color: confirmButtonColor,
                      buttonType: ButtonType.primary,
                      buttonSize: ButtonSize.large,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class AppBottomSheetExtendedRoute {
  AppBottomSheetExtendedRoute._();

  static Future<T?> openModalBottomSheet<T>({
    BuildContext? context,
    WidgetBuilder? builder,
    Widget? child,
    double? elevation,
    ShapeBorder? shape,
    Clip? clipBehavior,
    BoxConstraints? constraints,
    Color? barrierColor,
    bool isScrollControlled = false,
    bool useRootNavigator = false,
    bool isDismissible = true,
    bool enableDrag = true,
    bool? showDragHandle,
    bool useSafeArea = false,
    Color? backgroundColor,
    RouteSettings? routeSettings,
    AnimationController? transitionAnimationController,
    Offset? anchorPoint,
  }) {
    assert(
      (builder != null && child == null) || (builder == null && child != null),
    );

    return showModalBottomSheet<T>(
      context: context ?? navigatorKey.currentContext!,
      backgroundColor: backgroundColor ?? Colors.transparent,
      elevation: elevation,
      shape: shape,
      clipBehavior: clipBehavior,
      constraints: constraints,
      barrierColor: barrierColor,
      isScrollControlled: isScrollControlled,
      useRootNavigator: useRootNavigator,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      useSafeArea: useSafeArea,
      routeSettings: routeSettings,
      transitionAnimationController: transitionAnimationController,
      anchorPoint: anchorPoint,
      builder:
          builder ??
          (BuildContext context) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Wrap(children: <Widget>[if (child != null) child]),
            );
          },
    );
  }
}

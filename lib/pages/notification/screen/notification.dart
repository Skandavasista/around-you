import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/notification/screen/widget/notification_card.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen>
    with WidgetsBindingObserver {
  late final HomeCubit _homeCubit;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _homeCubit = context.read<HomeCubit>();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onScroll);
    _refresh();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onScroll() {
    // Trigger the next page a little before the very bottom for a smoother
    // feel. The cubit itself guards against re-entrancy / paging past the end.
    // Travel-mode notifications are a separate, non-paginated feed.
    if (_homeCubit.state.isTraveledMode) return;
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      _homeCubit.loadMoreNotifications();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  void _refresh() {
    // Always pull normal-mode notifications; also pull travel notifications
    // when in travel mode so a stale list doesn't appear empty after resume.
    _homeCubit.loadNotifications();
    if (_homeCubit.state.isTraveledMode) {
      _homeCubit.getTravelNotification();
    }
  }

  String getIconPath(String type) {
    switch (type.toLowerCase()) {
      case "trending":
        return ImagePath.fire;
      case "comment":
        return ImagePath.message_n;
      case "like":
        return ImagePath.heart;
      case "upvote":
        return ImagePath.upvote;
      default:
        return ImagePath.notification;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      onPopInvoked: (didPop) {
        if (!didPop || _homeCubit.isClosed) return;

        // Returning to Home must retain the active category and filter query.
        // Resetting the secondary user type here would set categoryIndex to 0.
        if (_homeCubit.state.userType == UserType.user) {
          _homeCubit.refreshCurrentFeed();
        } else {
          // Preserve the existing organization/blogger return behavior.
          _homeCubit.onChangeSecondaryUserType(
            userType: _homeCubit.state.backUserType,
            isUserProfileNeedToCall: false,
          );
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
        appBar: AppBar(
          backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
          title: Text("Notifications", style: CustomTextStyle.body1B()),
        ),

        body: SafeArea(
          // Bottom inset only: keeps anything pinned to the bottom - a Continue
          // button, an input bar, a sign-in link - clear of the system navigation
          // bar. top is false because the top inset is already handled.
          top: false,
          child: BlocConsumer<HomeCubit, HomeState>(
            // Re-pull data when the user toggles travel mode while on this screen.
            listenWhen:
                (prev, curr) => prev.isTraveledMode != curr.isTraveledMode,
            listener: (context, state) => _refresh(),
            builder: (context, state) {
              final isTravel = state.isTraveledMode;

              if (state.notificationApiStatus.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state.nearByBloggerPopUpModel.isEmpty) {
                final notifications = state.notifications;

                if (notifications.isEmpty && state.travelNotification.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 200.widthMultiplier),
                    child: Center(
                      child: EmptyDataWidget(
                        title: "Sorry no new notifications at the moment",
                      ),
                    ),
                  );
                }
                if (isTravel) {
                  return ListView.builder(
                    itemCount: state.travelNotification.length,
                    itemBuilder: (_, index) {
                      final n = state.travelNotification[index];

                      return GestureDetector(
                        onTap: () {
                          AppRoutes.appRouter.push(
                            Routes.postById,
                            extra: n.postId,
                          );
                        },
                        child: NotificationCard(
                          time: '',
                          isTravel: isTravel,
                          title: n.type,
                          selected: true, // unread → highlight
                          subTittle: n.message,
                          iconPath: getIconPath(''),
                        ),
                      );
                    },
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  itemCount:
                      notifications.length +
                      (state.hasMoreNotifications ? 1 : 0),
                  itemBuilder: (_, index) {
                    // Footer loader shown while the next page is being fetched.
                    if (index >= notifications.length) {
                      return Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 16.widthMultiplier,
                        ),
                        child: const Center(child: CircularProgressIndicator()),
                      );
                    }
                    final n = notifications[index];

                    return GestureDetector(
                      onTap: () {
                        AppRoutes.appRouter.push(
                          Routes.postById,
                          extra: n.postId,
                        );
                        context.read<HomeCubit>().markNotificationAsRead(n.id);
                      },
                      child: NotificationCard(
                        isTravel: isTravel,
                        time: TimeOfDay.fromDateTime(n.timestamp).format(context),
                        title: n.title,
                        selected: !n.read, // unread → highlight
                        subTittle: n.body,
                        iconPath: getIconPath(n.notificationType),
                      ),
                    );
                  },
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }
}

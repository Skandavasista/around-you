import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/chat/domain/chat_state.dart';
import 'package:around_you/pages/chat/screen/widget/chat_card.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late ChatCubit chatCubit;
  var userTypes = UserType.user;
  @override
  void initState() {
    super.initState();
    setState(() {
      userTypes = context.read<HomeCubit>().state.userType ?? UserType.user;
    });
    chatCubit = context.read<ChatCubit>();

    chatCubit.listenChats();
    chatCubit.listenOnlineUsers();
    chatCubit.listenRequests();
    if (userTypes == UserType.user) {
      chatCubit.onTabIndex(1);
    }
    if (userTypes == UserType.blogger) {
      chatCubit.onTabIndex(1);
    }
    if (userTypes == UserType.organization) {
      chatCubit.onTabIndex(2);
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : AppColors.neutral09,
      appBar: AppBar(
        centerTitle: true,

        backgroundColor: isDark ? Colors.black : AppColors.neutral09,
        title: RichText(
          text: TextSpan(
            text: LocaleKeys.around.tr(),
            style: CustomTextStyle.heading3B(
              color: isDark ? AppColors.neutral09 : Colors.black,
            ),
            children: [
              TextSpan(
                text: ' ${LocaleKeys.you.tr()}',
                style: CustomTextStyle.heading3B(color: AppColors.primary01),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<ChatCubit, ChatState>(
          builder: (context, state) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  16.toVerticalSizedBox,
                  Container(
                    margin: EdgeInsets.symmetric(horizontal: 60.widthMultiplier),
                    padding: EdgeInsets.all(4.widthMultiplier),
                    decoration: BoxDecoration(
                      color:
                          isDark
                              ? AppColors.neutral02.withValues(alpha: 0.4)
                              : AppColors.neutral08,
                      borderRadius: BorderRadius.circular(30.radiusMultiplier),
                      border: Border.all(
                        color:
                            isDark
                                ? AppColors.neutral05.withValues(alpha: 0.25)
                                : AppColors.neutral07,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (userTypes == UserType.blogger ||
                            userTypes == UserType.user)
                          Expanded(
                            child: typeOsChatWidget(
                              title:
                                  userTypes == UserType.blogger
                                      ? "User"
                                      : "Bloggers",
                              isSelected: state.tabIndex == 1,
                              context: context,
                              index: 1,
                              controller: chatCubit,
                              isDartMode: isDark,
                            ),
                          ),
                        if (userTypes == UserType.organization ||
                            userTypes == UserType.user)
                          Expanded(
                            child: typeOsChatWidget(
                              title:
                                  userTypes == UserType.organization
                                      ? "User"
                                      : "Organization",
                              isSelected: state.tabIndex == 2,
                              context: context,
                              index: 2,
                              controller: chatCubit,
                              isDartMode: isDark,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.widthMultiplier,
                      vertical: 16.heightMultiplier,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color:
                                  isDark
                                      ? AppColors.neutral02.withValues(alpha: 0.4)
                                      : AppColors.neutral08,
                              borderRadius: BorderRadius.circular(
                                30.radiusMultiplier,
                              ),
                              border: Border.all(
                                color:
                                    isDark
                                        ? AppColors.primary01.withValues(
                                          alpha: 0.5,
                                        )
                                        : AppColors.neutral07,
                                width: 1.2,
                              ),
                            ),
                            child: TextField(
                              controller: state.searchText,
                              style: CustomTextStyle.body2R(
                                color:
                                    isDark
                                        ? AppColors.neutral09
                                        : AppColors.neutral01,
                              ),
                              decoration: InputDecoration(
                                hintText: "Search chats...",
                                hintStyle: CustomTextStyle.body2R(
                                  color: AppColors.neutral05,
                                ),
                                prefixIcon: Padding(
                                  padding: EdgeInsets.all(12.widthMultiplier),
                                  child: Icon(
                                    Icons.search_rounded,
                                    color: AppColors.primary01,
                                    size: 22,
                                  ),
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 14.heightMultiplier,
                                ),
                              ),
                              onChanged: (value) {
                                chatCubit.searchChats();
                              },
                            ),
                          ),
                        ),
                        12.toHorizontalSizedBox,
                        GestureDetector(
                          onTap: () {
                            AppRoutes.appRouter.push(Routes.requestScreen);
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.widthMultiplier,
                              vertical: 8.heightMultiplier,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  isDark
                                      ? AppColors.neutral02.withValues(alpha: 0.4)
                                      : AppColors.neutral08,
                              borderRadius: BorderRadius.circular(
                                30.radiusMultiplier,
                              ),
                              border: Border.all(
                                color:
                                    isDark
                                        ? AppColors.neutral05.withValues(
                                          alpha: 0.25,
                                        )
                                        : AppColors.neutral07,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.edit_note_rounded,
                                  size: 16.widthMultiplier,
                                  color: AppColors.primary01,
                                ),
                                6.toHorizontalSizedBox,
                                Text(
                                  "Requests",
                                  style: CustomTextStyle.body4M(
                                    color:
                                        isDark
                                            ? AppColors.neutral09
                                            : AppColors.neutral01,
                                  ).copyWith(fontWeight: FontWeight.w600),
                                ),
                                6.toHorizontalSizedBox,
                                Container(
                                  width: 16.widthMultiplier,
                                  height: 16.widthMultiplier,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary01,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${state.requests.length}',
                                    style: CustomTextStyle.body4R(
                                      color: AppColors.neutral09,
                                    ).copyWith(
                                      fontSize: 10.textMultiplier,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // if (state.searchText.text.isEmpty) ...[
                  //   Padding(
                  //     padding: EdgeInsets.symmetric(
                  //       horizontal: 20.widthMultiplier,
                  //     ),
                  //     child: Text(
                  //       "Currently Active",
                  //       style: CustomTextStyle.body2B(),
                  //     ),
                  //   ),

                  //   SizedBox(
                  //     height: 160.widthMultiplier,
                  //     child: ListView.builder(
                  //       padding: EdgeInsets.only(
                  //         left: 20.widthMultiplier,
                  //         top: 16.heightMultiplier,
                  //       ),
                  //       shrinkWrap: true,
                  //       scrollDirection: Axis.horizontal,
                  //       itemCount: 5,
                  //       itemBuilder: (context, index) {
                  //         return Padding(
                  //           padding: EdgeInsets.only(right: 16.widthMultiplier),
                  //           child: Column(
                  //             children: [
                  //               Container(
                  //                 decoration: BoxDecoration(
                  //                   color: AppColors.primary03,
                  //                   borderRadius: BorderRadiusGeometry.circular(
                  //                     32.radiusMultiplier,
                  //                   ),
                  //                 ),
                  //                 child: ClipRRect(
                  //                   borderRadius: BorderRadiusGeometry.circular(
                  //                     24.radiusMultiplier,
                  //                   ),
                  //                   child: ImageLoader.asset(
                  //                     ImagePath.sampleChat,
                  //                     width: 90.widthMultiplier,
                  //                     height: 110.heightMultiplier,
                  //                   ),
                  //                 ),
                  //               ),
                  //               Text(
                  //                 "sdfs",
                  //                 style: CustomTextStyle.body2B(
                  //                   color: AppColors.neutral11,
                  //                 ),
                  //               ),
                  //             ],
                  //           ),
                  //         );
                  //       },
                  //     ),
                  //   ),
                  // ],
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      20.widthMultiplier,
                      4.heightMultiplier,
                      20.widthMultiplier,
                      8.heightMultiplier,
                    ),
                    child: Text(
                      "Recent Chats",
                      style: CustomTextStyle.body2B(
                        color: isDark ? AppColors.neutral09 : AppColors.neutral01,
                      ),
                    ),
                  ),
                  if (state.chatDetails.isEmpty) ...[
                    Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 100.heightMultiplier,
                      ),
                      child: Center(
                        child: EmptyDataWidget(title: 'No Chat Found!'),
                      ),
                    ),
                  ] else ...[
                    ListView.builder(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      itemCount: state.chatDetails.length,
                      itemBuilder: (context, index) {
                        if ((state.chatDetails[index]['status'] == 'accepted' ||
                                state.chatDetails[index]['status'] ==
                                    'pending') &&
                            state.chatDetails[index]['userType'] ==
                                userType(state.tabIndex)) {
                          return ChatCard(
                            lastMessage: state.chatDetails[index]['lastMessage'],
                            lastTime:
                                (state.chatDetails[index]['lastTimestamp']
                                        as Timestamp)
                                    .toDate()
                                    .toHHMM,
                            lastDate:
                                (state.chatDetails[index]['lastTimestamp']
                                        as Timestamp)
                                    .toDate()
                                    .toDDMMM,

                            userName: state.chatDetails[index]['otherUserName'],
                            image: state.chatDetails[index]['otherUserPhoto'],
                            unReadCount: state.chatDetails[index]['unreadCount'],
                            chatId: state.chatDetails[index]['chatId'],
                            userId: state.chatDetails[index]['otherUserId'],
                            guard:
                                state.chatGuard[state.chatDetails[index]['otherUserId']],
                          );
                        }
                        return SizedBox();
                      },
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget typeOsChatWidget({
    required String title,
    required bool isSelected,
    required int index,
    required BuildContext context,
    required ChatCubit controller,
    required bool isDartMode,
  }) {
    return GestureDetector(
      onTap: () => controller.onTabIndex(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(vertical: 10.widthMultiplier),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? AppColors.primary01.withValues(alpha: 0.18)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(28.radiusMultiplier),
          border: Border.all(
            color:
                isSelected
                    ? AppColors.primary01.withValues(alpha: 0.6)
                    : Colors.transparent,
            width: 1,
          ),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: AppColors.primary01.withValues(alpha: 0.35),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ]
                  : [],
        ),
        child: Center(
          child: Text(
            title,
            style: CustomTextStyle.body3M(
              color:
                  isSelected
                      ? (isDartMode ? AppColors.neutral09 : AppColors.primary01)
                      : (isDartMode
                          ? AppColors.neutral05
                          : AppColors.neutral03),
            ).copyWith(
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  String userType(int index) {
    switch (index) {
      case 0:
        return 'user';
      case 1:
        return 'blogger';
      case 2:
        return 'organization';
      default:
        return 'user';
    }
  }
}

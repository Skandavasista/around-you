import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/chat/domain/chat_state.dart';
import 'package:around_you/pages/chat/screen/chat_detail_screen.dart';
import 'package:around_you/pages/chat/screen/widget/chat_card.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChatRequestScreen extends StatefulWidget {
  const ChatRequestScreen({super.key});

  @override
  State<ChatRequestScreen> createState() => _ChatRequestScreenState();
}

class _ChatRequestScreenState extends State<ChatRequestScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? Colors.black : AppColors.neutral09,
      appBar: AppBar(
        titleSpacing: 0,
        backgroundColor: isDark ? Colors.black : AppColors.neutral09,
        scrolledUnderElevation: 0,

        title: BlocBuilder<ChatCubit, ChatState>(
          builder: (context, state) {
            return Text("Pending Request", style: CustomTextStyle.body1B());
          },
        ),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Container(
            color: AppColors.neutral07,
            height: 0.5.heightMultiplier,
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
            if (state.requests.isEmpty) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 150.heightMultiplier),
                child: Center(
                  child: EmptyDataWidget(title: "No Pending Request found"),
                ),
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: state.requests.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () {
                    AppRoutes.appRouter.push(
                      Routes.chatDetailsScreen,
                      extra: ChatDetailsScreenParms(
                        chatId: state.requests[index]['chatId'],
                        otherUserId: state.requests[index]['otherUserId'],
                        otherUserName: state.requests[index]['otherUserName'],
                        otherUserPhoto: state.requests[index]['otherUserPhoto'],
                      ),
                    );
                  },
                  child: ChatCard(
                    lastMessage: state.requests[index]['lastMessage'],
                    lastTime:
                        (state.requests[index]['lastTimestamp'] as Timestamp)
                            .toDate()
                            .toHHMM,
                    lastDate:
                        (state.requests[index]['lastTimestamp'] as Timestamp)
                            .toDate()
                            .toDDMMM,

                    userName: state.requests[index]['otherUserName'],
                    image: state.requests[index]['otherUserPhoto'],
                    unReadCount: state.requests[index]['unreadCount'],
                    chatId: state.requests[index]['chatId'],
                    userId: state.requests[index]['otherUserId'],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

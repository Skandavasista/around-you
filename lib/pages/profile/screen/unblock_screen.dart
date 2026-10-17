import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/screen/widget/unblock/unblock_card.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UnBlockPage {
  final String? userProfile;
  final String? userName;
  final String? fullName;
  final String? entityType;

  final String? id;
  UnBlockPage({
    this.fullName,
    this.userName,
    this.userProfile,
    this.id,
    this.entityType,
  });
}

class UnblockScreen extends StatefulWidget {
  const UnblockScreen({super.key});

  @override
  State<UnblockScreen> createState() => _UnblockScreenState();
}

class _UnblockScreenState extends State<UnblockScreen> {
  @override
  void initState() {
    super.initState();
    final userType = context.read<HomeCubit>().state.userType;
    if (userType == UserType.user) {
      context.read<ProfileCubit>().getBlockedUser();
    } else if (userType == UserType.blogger) {
      context.read<ProfileCubit>().getBlockedBlogUser();
    } else if (userType == UserType.organization) {
      context.read<ProfileCubit>().getBlockedOrgsUser();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          "Blocked Account",
          style: CustomTextStyle.heading3M().copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (state.blockedApiStatus.isLoading) {
              return Center(child: GradientCircularProgressIndicator());
            }
            if (state.listOfUnBlockUser.isEmpty) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 250.heightMultiplier),
                child: Center(
                  child: EmptyDataWidget(title: "No Blocked User Found"),
                ),
              );
            }
            return Column(
              children: [
                ...List.generate(
                  state.listOfUnBlockUser.length,
                  (index) => UnblockCard(
                    profilePhoto:
                        state.listOfUnBlockUser[index].userProfile ?? "",
                    fullName: state.listOfUnBlockUser[index].fullName ?? "",
                    userName: state.listOfUnBlockUser[index].userName ?? "",
                    id: state.listOfUnBlockUser[index].id ?? "",
                    userType: state.listOfUnBlockUser[index].entityType ?? '',
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

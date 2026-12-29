import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/screen/widget/unblock/unblock_card.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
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
    final background = isDark ? Colors.black : Colors.white;
    final foreground = isDark ? Colors.white : const Color(0xFF151A17);
    final muted = isDark ? const Color(0xFFB5B5B5) : const Color(0xFF626B65);
    final accent = isDark ? const Color(0xFF82DCA3) : AppColors.primary01;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: foreground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Blocked Accounts',
          style: CustomTextStyle.heading3M().copyWith(
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            final accounts = state.listOfUnBlockUser;
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(Icons.shield_outlined, size: 36, color: accent),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            "Accounts you've blocked can't see your profile, posts or interact with you on Around You.",
                            style: CustomTextStyle.body3R(color: foreground)
                                .copyWith(height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (state.blockedApiStatus.isLoading)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: GradientCircularProgressIndicator()),
                  )
                else if (accounts.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDark
                                    ? const Color(0xFF14291C)
                                    : const Color(0xFFE8F4EC),
                              ),
                              child: Icon(
                                Icons.shield_outlined,
                                size: 32,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No blocked accounts',
                              textAlign: TextAlign.center,
                              style: CustomTextStyle.body1B(color: foreground),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Accounts you block will appear here.',
                              textAlign: TextAlign.center,
                              style: CustomTextStyle.body3R(color: muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final account = accounts[index];
                          return UnblockCard(
                            profilePhoto: account.userProfile ?? '',
                            fullName: account.fullName ?? '',
                            userName: account.userName ?? '',
                            id: account.id ?? '',
                            userType: account.entityType ?? '',
                          );
                        },
                        childCount: accounts.length,
                      ),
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

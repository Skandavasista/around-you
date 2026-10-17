import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/screen/profile.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LeadershipBoardParms {
  final String userId;
  final String profile;
  final String userName;
  final String fullName;
  LeadershipBoardParms({
    required this.fullName,
    required this.profile,
    required this.userId,
    required this.userName,
  });
}

class LeaderboardScreen extends StatefulWidget {
  @override
  _LeaderboardScreenState createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  int selectedPeriod = 1;
  final now = DateTime.now();
  @override
  initState() {
    super.initState();
    context.read<ProfileCubit>().onDateFilterChanged(0);
    context.read<ProfileCubit>().clearLeaderShipBoard();
    context.read<ProfileCubit>().getUserLeaderShip();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF363f2c),
      appBar: AppBar(backgroundColor: const Color(0xFF363f2c), elevation: 0),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            final users = state.leaderShipParms;

            return Column(
              children: [
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 20.widthMultiplier),
                  decoration: BoxDecoration(
                    color: Color(0xFF2c3129),
                    borderRadius: BorderRadius.circular(12.radiusMultiplier),
                  ),
                  child: Row(
                    children: [
                      _buildPeriodTab("All Time", 0, state.leaderFilter == 0),
                      _buildPeriodTab("Daily", 1, state.leaderFilter == 1),
                      _buildPeriodTab("Monthly", 2, state.leaderFilter == 2),
                      _buildPeriodTab("Yearly", 3, state.leaderFilter == 3),
                    ],
                  ),
                ),
                if (state.leaderShipApiStatus.isLoading) ...[
                  GradientCircularProgressIndicator(),
                ],
                if (users.isEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: 200.heightMultiplier,
                    ),
                    child: Center(
                      child: EmptyDataWidget(title: "No Data Found!"),
                    ),
                  ),
                ],

                20.toVerticalSizedBox,
                if (users.isNotEmpty)
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        final firstSize = 64.widthMultiplier;
                        final sideSize = 57.widthMultiplier;
                        final labelWidth = 90.widthMultiplier;

                        // Podium asset uses 40px horizontal inset — slot centers
                        // are fractions of (w - 80), not of full width.
                        const podiumPad = 40.0;
                        final assetW = w - podiumPad * 2;

                        // Tuned from design (360px); side slots between first
                        // pass and inward nudge so they sit in the column centers.
                        const centerSlot = 0.507;
                        const leftSlot = 0.212;
                        const rightSlot = 0.810;

                        double slotCenterX(double assetFrac) =>
                            podiumPad + assetW * assetFrac;

                        double leftForSlot(double size, double assetFrac) =>
                            (slotCenterX(assetFrac) - size / 2).clamp(
                              0.0,
                              w - size,
                            );

                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(40.0),
                              child: ImageLoader.asset(
                                ImagePath.leaderships,
                                width: double.maxFinite,
                              ),
                            ),
                            Positioned(
                              left: w * 0.19,
                              right: w * 0.12,
                              top: 16.widthMultiplier,
                              child: ImageLoader.asset(ImagePath.goldMedal),
                            ),
                            if (users.isNotEmpty) ...[
                              Positioned(
                                left: leftForSlot(firstSize, centerSlot),
                                top: 72.widthMultiplier,
                                child: _PodiumAvatar(
                                  imageUrl: users[0].profilePic,
                                  size: firstSize,
                                  isPodiumSlot: true,
                                ),
                              ),
                              Positioned(
                                left: leftForSlot(labelWidth, centerSlot),
                                top: 150.widthMultiplier,
                                width: labelWidth,
                                child: Text(
                                  users[0].fullName.formattedName,
                                  style: CustomTextStyle.body2M(
                                    color: AppColors.neutral09,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            if (users.length > 1) ...[
                              Positioned(
                                left: leftForSlot(sideSize, leftSlot),
                                top: 121.widthMultiplier,
                                child: _PodiumAvatar(
                                  imageUrl: users[1].profilePic,
                                  size: sideSize,
                                  isPodiumSlot: true,
                                ),
                              ),
                              Positioned(
                                left: leftForSlot(labelWidth, leftSlot),
                                top: 181.widthMultiplier,
                                width: labelWidth,
                                child: Text(
                                  users[1].fullName.formattedName,
                                  style: CustomTextStyle.body2M(
                                    color: AppColors.neutral09,
                                  ).copyWith(fontSize: 12),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            if (users.length > 2) ...[
                              Positioned(
                                left: leftForSlot(sideSize, rightSlot),
                                top: 121.widthMultiplier,
                                child: _PodiumAvatar(
                                  imageUrl: users[2].profilePic,
                                  size: sideSize,
                                  isPodiumSlot: true,
                                ),
                              ),
                              Positioned(
                                left: leftForSlot(labelWidth, rightSlot),
                                top: 181.widthMultiplier,
                                width: labelWidth,
                                child: Text(
                                  users[2].fullName.formattedName,
                                  style: CustomTextStyle.body2M(
                                    color: AppColors.neutral09,
                                  ).copyWith(fontSize: 12),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],

                            Positioned(
                              top: 240.widthMultiplier,
                              right: 0,
                              left: 0,
                              bottom: 0,
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(20),
                                  ),
                                ),
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(20),
                                  itemCount: users.length,
                                  itemBuilder: (context, index) {
                                    final user = users[index];
                                    final position = index + 1;

                                    return GestureDetector(
                                      onTap: () {
                                        AppRoutes.appRouter.push(
                                          Routes.profile,
                                          extra: ProfileParms(
                                            userId: user.userId,
                                            bloggerId: '',
                                            organizationId: '',
                                          ),
                                        );
                                      },
                                      child: Container(
                                        margin: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              user.fullName == "You"
                                                  ? const Color(0xFF536724)
                                                  : const Color(0xFF252728),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Text(
                                              position.toString(),
                                              style: CustomTextStyle.body2B(
                                                color: AppColors.neutral09,
                                              ).copyWith(
                                                fontSize: 12.textMultiplier,
                                              ),
                                            ),
                                            const SizedBox(width: 16),
                                            _PodiumAvatar(
                                              imageUrl: user.profilePic,
                                              size: 32.widthMultiplier,
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    user.fullName,
                                                    style:
                                                        CustomTextStyle.body2M(
                                                          color:
                                                              AppColors
                                                                  .neutral09,
                                                        ).copyWith(
                                                          fontSize:
                                                              12.textMultiplier,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                  Text(
                                                    "Memory Dropped : ${user.memoriesDropped}",
                                                    style:
                                                        CustomTextStyle.body4M(
                                                          color:
                                                              AppColors
                                                                  .neutral09,
                                                        ).copyWith(
                                                          fontSize:
                                                              10.textMultiplier,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (index == 0)
                                              Text(
                                                "Wanderer",
                                                style: CustomTextStyle.body4M(
                                                  color: Color(0XFF00CCE3),
                                                ),
                                              ),
                                            if (index == 1)
                                              Text(
                                                "Story Weaver",
                                                style: CustomTextStyle.body4M(
                                                  color: Color(0XFFB2B2B2),
                                                ),
                                              ),
                                            if (index == 2)
                                              Text(
                                                "Echo Legend",
                                                style: CustomTextStyle.body4M(
                                                  color: Color(0XFFAFE401),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPeriodTab(String text, int index, bool isSelected) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          context.read<ProfileCubit>().onDateFilterChanged(index);
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 16.heightMultiplier),
          margin: EdgeInsets.symmetric(
            vertical: 6.heightMultiplier,
            horizontal: 2.widthMultiplier,
          ),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF373837) : Colors.transparent,
            borderRadius: BorderRadius.circular(12.radiusMultiplier),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white70,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular profile image — square clip + [BoxFit.cover] for all slots.
class _PodiumAvatar extends StatelessWidget {
  final String imageUrl;
  final double size;

  /// Draw image slightly larger inside the clip (podium white ring on asset).
  final bool isPodiumSlot;

  const _PodiumAvatar({
    required this.imageUrl,
    required this.size,
    this.isPodiumSlot = false,
  });

  static const _bg = Color(0xFF2c3129);

  @override
  Widget build(BuildContext context) {
    final hasUrl = imageUrl.trim().isNotEmpty;
    final overscan = isPodiumSlot ? 1.15 : 1.0;

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        clipBehavior: Clip.antiAlias,
        child: ColoredBox(
          color: _bg,
          child:
              hasUrl
                  ? Center(
                    child: SizedBox(
                      width: size * overscan,
                      height: size * overscan,
                      child: CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => const ColoredBox(color: _bg),
                        errorWidget: (_, __, ___) => _fallbackLogo(),
                      ),
                    ),
                  )
                  : _fallbackLogo(),
        ),
      ),
    );
  }

  Widget _fallbackLogo() {
    return Center(
      child: ImageLoader.asset(
        ImagePath.logo,
        width: size * 0.5,
        height: size * 0.5,
        fit: BoxFit.contain,
      ),
    );
  }
}

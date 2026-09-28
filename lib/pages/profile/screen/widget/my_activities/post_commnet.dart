import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/video_s.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PostCommentParms {
  final String media;
  final String comment;
  PostCommentParms({required this.media, required this.comment});
}

class PostComment extends StatefulWidget {
  const PostComment({super.key});

  @override
  State<PostComment> createState() => _PostCommentState();
}

class _PostCommentState extends State<PostComment> {
  String profilePhoto = '';
  final ScrollController _scrollController = ScrollController();
  @override
  initState() {
    super.initState();
    setState(() {
      profilePhoto =
          context
              .read<HomeCubit>()
              .state
              .userProfileModel
              ?.profile
              ?.firstOrNull
              ?.profilePic ??
          "";
    });
    _scrollController.addListener(() {
      final cubit = context.read<ProfileCubit>();
      final state = cubit.state;

      // Trigger pagination when user scrolls near bottom
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !state.isLoadingMore &&
          state.hasMore) {
        cubit.getUserPostsComment(loadMore: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        if (state.getCommentPostApiStatus.isLoading) {
          return Center(child: GradientCircularProgressIndicator());
        }
        if (state.postCommentList.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 200.heightMultiplier),
            child: Center(child: EmptyDataWidget(title: "No Save Post Found!")),
          );
        }
        return SingleChildScrollView(
          child: Column(
            children: [
              12.toVerticalSizedBox,
              ...List.generate(
                state.postCommentList.length,
                (index) => commentWidget(
                  media: state.postCommentList[index].media,
                  commentText: state.postCommentList[index].comment,
                  userProfile: profilePhoto,
                ),
              ),
              if (state.isLoadingMore)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 20.heightMultiplier),
                  child: GradientCircularProgressIndicator(),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget commentWidget({
    required String userProfile,
    required String media,
    required String commentText,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 16.widthMultiplier,
        vertical: 4,
      ),
      margin: EdgeInsets.only(bottom: 12.heightMultiplier),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.neutral06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ClipRRect(
            borderRadius: BorderRadiusGeometry.circular(200.radiusMultiplier),
            child: ImageLoader.cachedNetworkImage(
              userProfile,
              width: 44.widthMultiplier,
              height: 44.heightMultiplier,
              fit: BoxFit.fill,
            ),
          ),
          16.toHorizontalSizedBox,
          Expanded(
            child: Text(
              commentText,
              style: CustomTextStyle.body2M(),
              softWrap: true,
              overflow: TextOverflow.visible, // or TextOverflow.clip
            ),
          ),
          // Spacer(),
          MediaPreview(
            url: media,

            width: 80.widthMultiplier,
            height: 60.heightMultiplier,
            top: 20,
            bottom: 20,
            right: 20,
            left: 20,
            showController: false,
            navigateToVideoPlayer: true,
            autoPlay: false,
          ),
        ],
      ),
    );
  }
}

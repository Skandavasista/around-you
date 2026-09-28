import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/video_s.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class VotedPost extends StatefulWidget {
  const VotedPost({super.key});

  @override
  State<VotedPost> createState() => _VotedPostState();
}

class _VotedPostState extends State<VotedPost> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(() {
      final cubit = context.read<ProfileCubit>();
      final state = cubit.state;

      // Trigger pagination when user scrolls near bottom
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !state.isLoadingMore &&
          state.hasMore) {
        cubit.getLikedPost(loadMore: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        if (state.getLikedPostApiStatus.isLoading) {
          return const Center(child: GradientCircularProgressIndicator());
        }

        if (state.votedModel.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 200.heightMultiplier),
            child: const EmptyDataWidget(title: "No Liked Post Found!"),
          );
        }

        return Stack(
          children: [
            GridView.builder(
              controller: _scrollController,
              padding: EdgeInsets.all(8.widthMultiplier),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: state.votedModel.length,
              itemBuilder: (context, index) {
                final post = state.votedModel[index];

                // if (post.mediaFiles.firstOrNull?.contains('.mp4') == true ||
                //     post.mediaFiles.firstOrNull?.contains('.mov') == true ||
                //     post.mediaFiles.firstOrNull?.contains('.avi') == true ||
                //     post.mediaFiles.firstOrNull?.contains('.mkv') == true) {
                return MediaPreview(
                  url: post.mediaFiles.firstOrNull ?? '',

                  width: 250.widthMultiplier,
                  height: 250.heightMultiplier,
                  showController: false,
                  navigateToVideoPlayer: true,
                  autoPlay: false,
                );
                // }
                // return ImageLoader.cachedNetworkImage(
                //   post.mediaFiles.firstOrNull ?? '',
                //   width: 250.widthMultiplier,
                //   height: 250.heightMultiplier,
                //   fit: BoxFit.cover,
                // );
              },
            ),

            // ✅ Bottom circular loader (like Instagram)
            if (state.isLoadingMore)
              Positioned(
                left: 0,
                right: 0,
                bottom: 16.heightMultiplier,
                child: const Center(child: GradientCircularProgressIndicator()),
              ),
          ],
        );
      },
    );
  }
}

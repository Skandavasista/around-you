import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:around_you/shared/video_s.dart'; // IMPORTANT

class SavedPost extends StatefulWidget {
  const SavedPost({super.key});

  @override
  State<SavedPost> createState() => _SavedPostState();
}

class _SavedPostState extends State<SavedPost> {
  final ScrollController _scrollController = ScrollController();

  /// 👇 Same as HomeScreen
  MediaPreviewController? videoController;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(() {
      final cubit = context.read<ProfileCubit>();
      final state = cubit.state;

      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !state.isLoadingMore &&
          state.hasMore) {
        cubit.getUserSavePost(loadMore: true);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        /// SHOW LOADER
        if (state.getSavePostApiStatus.isLoading) {
          return const Center(child: GradientCircularProgressIndicator());
        }

        /// EMPTY LIST
        if (state.userPostModel.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 200.heightMultiplier),
            child: const Center(
              child: EmptyDataWidget(title: "No Save Post Found!"),
            ),
          );
        }

        /// MAIN LIST VIEW
        return ListView.builder(
          controller: _scrollController,
          itemCount: state.userPostModel.length + (state.isLoadingMore ? 1 : 0),
          itemBuilder: (context, index) {
            /// Bottom Loader for pagination
            if (index == state.userPostModel.length) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 20.heightMultiplier),
                child: const Center(child: GradientCircularProgressIndicator()),
              );
            }

            final post = state.userPostModel[index];
            final cubit = context.read<ProfileCubit>();
            final home = context.read<HomeCubit>();
            final id = post.postId ?? '';
            final author = post.userId ?? '';
            final own = home.isMe(author);
            final userViewer = home.state.userType == UserType.user;
            Future<void> result(Future<bool> operation, String failure) async {
              if (!await operation && mounted) {
                ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(failure)));
              }
            }

            return VisibilityDetector(
              key: Key('save_post_${post.postId ?? index}'),

              /// 👇 EXACT SAME LOGIC FROM HomeScreen
              onVisibilityChanged: (info) {
                final visible = info.visibleFraction * 100;

                if (visible > 80) {
                  videoController?.play();
                } else {
                  videoController?.pause();
                }
              },

              child: CommonPostWidget(
                // Keyed by post id, as the home feed is: removing an
                // item otherwise leaves the next one reusing the removed
                // row's State, including its video controller.
                key: ValueKey(post.postId),
                enableRouting: true,
                commonPostWidgetDetails: post,

                /// 👇 VERY IMPORTANT: Same setter logic from HomeScreen
                videoControllerSetter: (ctrl) {
                  videoController = ctrl;
                },

                onBlock: userViewer && !own && author.isNotEmpty ? () => result(cubit.removePreviewPost(id, post.userType, block: true), 'Unable to block account.') : null,
                deletePost: userViewer && own && post.userType == 'user' ? () => result(cubit.removePreviewPost(id, post.userType, block: false), 'Unable to delete post.') : null,
                onUnsave: () => result(cubit.togglePreviewSave(id, post.userType, removeWhenUnsaved: true), 'Unable to remove saved post.'),
                onSave: () => result(cubit.togglePreviewSave(id, post.userType), 'Unable to save post.'),
                onFollow: userViewer && !own && author.isNotEmpty ? () => result(cubit.setPreviewFollow(id, post.userType, true), 'Unable to follow account.') : null,
                onUnFollow: userViewer && !own && author.isNotEmpty ? () => result(cubit.setPreviewFollow(id, post.userType, false), 'Unable to unfollow account.') : null,

                /// UPVOTE
                onUpvote: () async {
                  final success = await context.read<ProfileCubit>().togglePreviewLike(
                    post.postId ?? '', post.userType,
                  );
                  if (!success && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Unable to update like. Please try again.')),
                    );
                  }
                },
              ),
            );
          },
        );
      },
    );
  }
}

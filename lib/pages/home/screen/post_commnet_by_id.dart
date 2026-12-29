import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/shared/appbar/custom_app_bar.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PostCommentByIdScreen extends StatefulWidget {
  final String id;
  const PostCommentByIdScreen({super.key, required this.id});
  @override
  State<PostCommentByIdScreen> createState() => _PostCommentByIdScreenState();
}
class _PostCommentByIdScreenState extends State<PostCommentByIdScreen> {
  late final HomeCubit homeCubit;
  @override
  void initState() {
    super.initState();
    homeCubit = context.read<HomeCubit>();
    homeCubit.resetTheComment();
    homeCubit.postDetailsById(widget.id);
  }
  @override
  void didUpdateWidget(covariant PostCommentByIdScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) homeCubit.postDetailsById(widget.id);
  }
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTravelMode = context.watch<HomeCubit>().state.isTraveledMode;
    return Scaffold(
      appBar: CustomAppBar(showIcon: false, backgroundColor: isTravelMode ? const Color(0xFF005610) : null, isTraveledMode: isTravelMode, isNotification: true),
      backgroundColor: isDark ? AppColors.neutral10 : AppColors.neutral09,
      body: SafeArea(top: false, child: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          if (state.postByIdApiStatus.isLoading) return Center(child: GradientCircularProgressIndicator());
          if (state.postByIdApiStatus == ApiStatus.failed ||
              state.postById == null || state.postById?.postId != widget.id) {
            return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const EmptyDataWidget(title: 'Post unavailable or unable to load.'),
              TextButton(onPressed: () => homeCubit.postDetailsById(widget.id),
                child: const Text('Retry')),
            ]));
          }
          final post = state.postById!;
          final author = post.userId ?? '';
          final canFollow = state.userType == UserType.user && author.isNotEmpty &&
              !homeCubit.isMe(author) && post.isEdit != true && post.isFollowed != null;
          return SingleChildScrollView(child: CommonPostWidget(
            key: ValueKey(post.postId),
            commonPostWidgetDetails: post,
            isFromPostByIdScreen: true,
            enableRouting: true,
            hideOption: false,
            onUpvote: () => homeCubit.toggleSinglePostLike(widget.id),
            onSave: () => homeCubit.toggleSinglePostSave(widget.id),
            onUnsave: () => homeCubit.toggleSinglePostSave(widget.id),
            onFollow: canFollow ? () => homeCubit.followUser(
              bloggerId: author, isFollow: true, index: 0, fromPostByIdScreen: true,
            ) : null,
            onUnFollow: canFollow ? () => homeCubit.followUser(
              bloggerId: author, isFollow: false, index: 0, fromPostByIdScreen: true,
            ) : null,
            onBlock: !homeCubit.isMe(author) && author.isNotEmpty ? () async {
              final removed = await homeCubit.removeSinglePost(widget.id, block: true);
              if (mounted && removed && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).maybePop();
            } : null,
            deletePost: homeCubit.isMe(author) ? () async {
              final removed = await homeCubit.removeSinglePost(widget.id, block: false);
              if (mounted && removed && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).maybePop();
            } : null,
          ));
        },
      )),
    );
  }
}

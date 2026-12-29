import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/chat/domain/chat_state.dart';
import 'package:around_you/pages/chat/model/chat_guard_model.dart';
import 'package:around_you/pages/chat/screen/widget/block_user_action.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';

class ChatDetailsScreenParms {
  final String chatId;
  final String otherUserId;
  final String otherUserName;
  final String otherUserPhoto;
  final String? deferredPeerType;
  ChatDetailsScreenParms({
    required this.chatId,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserPhoto,
    this.deferredPeerType,
  });
}

class ChatDetailScreen extends StatefulWidget {
  final ChatDetailsScreenParms parms;
  const ChatDetailScreen({super.key, required this.parms});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen>
    with WidgetsBindingObserver {
  final _chatController = InMemoryChatController();

  late final ChatCubit chatCubit;

  late String _chatId;
  bool _preparing = false;
  String? _setupError;
  bool _threadStarted = false;
  bool get _deferred => widget.parms.deferredPeerType != null;

  @override
  void initState() {
    super.initState();
    chatCubit = context.read<ChatCubit>();
    _chatId = widget.parms.chatId;
    if (_deferred) {
      _preparing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _prepareThread();
      });
    } else {
      _startThread();
      chatCubit.loadActiveChatGuard(widget.parms.otherUserId);
    }
  }

  void _startThread() {
    _threadStarted = true;
    chatCubit.setCurrentUserOnline();
    chatCubit.listenToUserOnlineStatus(widget.parms.otherUserId);
    chatCubit.listenToMessages(_chatId);
  }

  Future<void> _prepareThread() async {
    if (!mounted || _threadStarted) return;
    setState(() { _preparing = true; _setupError = null; });
    final timer = Stopwatch()..start();
    final actor = chatCubit.state.currentUserId;
    try {
      final guard = await chatCubit.loadActiveChatGuard(widget.parms.otherUserId);
      if (!mounted) return;
      if (actor.isEmpty || actor != chatCubit.state.currentUserId) {
        throw StateError('Chat account changed');
      }
      debugPrint('[CHAT] permission elapsed_ms=${timer.elapsedMilliseconds}');
      if (!guard.allowed) {
        setState(() { _preparing = false; _setupError = guard.denialMessage; });
        return;
      }
      final id = await chatCubit.startChat(
        widget.parms.otherUserId, widget.parms.deferredPeerType!,
      );
      if (!mounted) return;
      if (actor != chatCubit.state.currentUserId) throw StateError('Chat account changed');
      _chatId = id;
      _startThread();
      setState(() => _preparing = false);
      debugPrint('[CHAT] thread ready elapsed_ms=${timer.elapsedMilliseconds}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _preparing = false;
        _setupError = 'Unable to open chat. Please try again.';
      });
      debugPrint('[CHAT] setup failed elapsed_ms=${timer.elapsedMilliseconds}');
    }
  }

  /// The verdict for THIS thread. activeChatGuard is shared state, so a
  /// verdict left over from another peer must not be applied here.
  /// Guards against a second tap while the first block is still in flight.
  bool _blocking = false;

  /// Confirms, blocks, then leaves the thread.
  ///
  /// The dialog, the API call and the snackbar live in BlockUserAction because
  /// a long press on an inbox row offers the same thing — two copies of
  /// safety-critical wording would eventually disagree.
  Future<void> _confirmBlock() async {
    if (_blocking) return;
    _blocking = true;
    try {
      final blocked = await BlockUserAction.confirmAndBlock(
        context,
        otherUserId: widget.parms.otherUserId,
        otherUserName: widget.parms.otherUserName,
      );
      if (!blocked || !mounted) return;
      // The thread is now unusable, so do not leave the user sitting in it.
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } finally {
      _blocking = false;
    }
  }

  ChatGuardResult? _guardFor(ChatState state) {
    final guard = state.activeChatGuard;
    if (guard == null) return null;
    return guard.otherEntityId == widget.parms.otherUserId ? guard : null;
  }

  @override
  void dispose() {
    _chatController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    if (_threadStarted) chatCubit.setCurrentUserOffline();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Handle app lifecycle changes
    switch (state) {
      case AppLifecycleState.resumed:
        chatCubit.setCurrentUserOnline();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        chatCubit.setCurrentUserOffline();
        break;
      default:
        chatCubit.setCurrentUserOffline();
        break;
    }
  }

  String _getOnlineStatusText(bool isOnline, DateTime? lastSeen) {
    if (isOnline) {
      return 'Online';
    } else if (lastSeen != null) {
      final now = DateTime.now();
      final difference = now.difference(lastSeen);

      if (difference.inMinutes < 1) {
        return 'Last seen just now';
      } else if (difference.inHours < 1) {
        return 'Last seen ${difference.inMinutes}m ago';
      } else if (difference.inDays < 1) {
        return 'Last seen ${difference.inHours}h ago';
      } else {
        return 'Last seen ${difference.inDays}d ago';
      }
    }
    return 'Offline';
  }

  void _updateChatController(List<Message> messages) {
    // setMessages, not a loop of insertMessage.
    //
    // insertMessage only skips a message it already holds by VALUE equality,
    // and throws on a duplicate id otherwise. A message therefore had to be
    // byte-identical to be skipped — which stops being true the moment a
    // just-sent message's server timestamp resolves and its createdAt changes.
    // Replacing the list handles new, changed and removed messages alike.
    final next = messages.reversed.toList();

    // Skip when nothing actually changed. The listener also fires on pure
    // metadata changes — a local write landing on the server — and replacing
    // the list with an identical one makes the animated list rebuild for no
    // reason, which is what made a just-sent bubble flicker.
    final current = _chatController.messages;
    if (current.length == next.length) {
      var unchanged = true;
      for (var i = 0; i < next.length; i++) {
        if (current[i] != next[i]) {
          unchanged = false;
          break;
        }
      }
      if (unchanged) return;
    }

    _chatController.setMessages(next);
  }

  Widget _barredNotice(ChatGuardResult guard, bool isDark) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        width: double.infinity,
        color: isDark ? AppColors.neutral02 : AppColors.neutral08,
        padding: EdgeInsets.symmetric(
          horizontal: 16.widthMultiplier,
          vertical: 14.heightMultiplier,
        ),
        child: SafeArea(
          top: false,
          child: Text(
            guard.denialMessage,
            textAlign: TextAlign.center,
            style: CustomTextStyle.body3R(color: AppColors.neutral05),
          ),
        ),
      ),
    );
  }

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
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadiusGeometry.circular(
                    100.radiusMultiplier,
                  ),
                  child: ImageLoader.profileAvatar(widget.parms.otherUserPhoto, width: 44.widthMultiplier, height: 44.heightMultiplier),
                ),
                16.toHorizontalSizedBox,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.parms.otherUserName,
                      style: CustomTextStyle.body1B(),
                    ),
                    if (!_preparing && _setupError == null && (_guardFor(state)?.allowed ?? true))
                      Row(
                        children: [
                          Text(
                            _getOnlineStatusText(
                              state.otherUserOnline,
                              state.otherUserLastSeen,
                            ),
                            style: CustomTextStyle.body4R(
                              color: AppColors.neutral05,
                            ),
                          ),
                          4.toHorizontalSizedBox,
                          Container(
                            padding: EdgeInsets.all(2.widthMultiplier),
                            decoration: BoxDecoration(
                              color: AppColors.semantic02,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            );
          },
        ),
        actions: [
          BlocBuilder<ChatCubit, ChatState>(
            builder: (context, state) {
              // Nothing to block in a thread with yourself, and a deleted
              // account cannot be blocked either — the guard already closes
              // the composer in both cases.
              if (_preparing || _setupError != null) return const SizedBox.shrink();
              final reason = _guardFor(state)?.reason;
              if (reason == ChatGuardReason.self ||
                  reason == ChatGuardReason.deleted) {
                return const SizedBox.shrink();
              }
              return PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert,
                  color: isDark ? AppColors.neutral09 : AppColors.neutral01,
                ),
                color: isDark ? AppColors.neutral01 : AppColors.neutral09,
                onSelected: (value) {
                  if (value == 'block') _confirmBlock();
                },
                itemBuilder:
                    (context) => [
                      PopupMenuItem<String>(
                        value: 'block',
                        child: Row(
                          children: [
                            Icon(
                              Icons.block,
                              size: 18.widthMultiplier,
                              color: AppColors.semantic01,
                            ),
                            8.toHorizontalSizedBox,
                            Text(
                              'Block',
                              style: CustomTextStyle.body2M(
                                color: AppColors.semantic01,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
              );
            },
          ),
        ],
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
        child: BlocConsumer<ChatCubit, ChatState>(
          listener: (context, state) {
            // Update chat controller when messages change
            if (_threadStarted && state.messagesLoading == ApiStatus.success) {
              _updateChatController(state.messages);
            }
          },
          builder: (context, state) {
            if (_preparing) {
              return Center(child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.primary01),
                  const SizedBox(height: 12),
                  const Text('Opening chat...'),
                ],
              ));
            }
            if (_setupError != null) {
              return Center(child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_setupError!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  TextButton(onPressed: _prepareThread, child: const Text('Retry')),
                ]),
              ));
            }
            if (state.messagesLoading == ApiStatus.loading) {
              return Center(
                child: CircularProgressIndicator(color: AppColors.primary01),
              );
            }

            final guard = _guardFor(state);
            final barred = guard != null && !guard.allowed;

            return Chat(
              backgroundColor:
                  isDark ? AppColors.neutral01 : AppColors.neutral09,
              chatController: _chatController,
              currentUserId: state.currentUserId,
              decoration: BoxDecoration(
                color: isDark ? AppColors.neutral01 : AppColors.neutral09,
              ),
              timeFormat: DateFormat('hh:mm a'),
              // History stays readable when barred; only the composer is
              // replaced, so the notice sits where the input would be.
              builders:
                  barred
                      ? Builders(
                        composerBuilder:
                            (context) => _barredNotice(guard, isDark),
                      )
                      : null,
              onMessageSend: (text) {
                chatCubit.sendMessage(
                  chatId: _chatId,
                  text: text,
                  otherUserId: widget.parms.otherUserId,
                );
              },
              resolveUser: (String userId) async {
                if (userId == state.currentUserId) {
                  return User(id: userId, name: 'You');
                } else {
                  return User(
                    id: userId,
                    name: widget.parms.otherUserName,
                    imageSource:
                        widget.parms.otherUserPhoto.isNotEmpty
                            ? widget.parms.otherUserPhoto
                            : null,
                  );
                }
              },
              theme: CustomChatTheme.theme,
            );
          },
        ),
      ),
    );
  }
}

class CustomChatTheme {
  static ChatTheme get theme {
    final isDark = navigatorKey.currentContext!.isDarkMode;
    return ChatTheme(
      typography: ChatTypography(
        bodyLarge: CustomTextStyle.body2B(color: AppColors.neutral06),
        bodyMedium: CustomTextStyle.body2M(),
        bodySmall: CustomTextStyle.body3R(),
        labelLarge: CustomTextStyle.body3R(),
        labelMedium: CustomTextStyle.body2B(),
        labelSmall: CustomTextStyle.body3R(
          color: AppColors.neutral06,
        ), //for time
      ),
      colors: ChatColors(
        primary: Color(0XFFD0ECE8),
        onPrimary: AppColors.neutral02,

        surface:
            isDark
                ? AppColors.neutral01
                : AppColors.neutral09, // chat background

        surfaceContainer:
            isDark
                ? AppColors.neutral01
                : AppColors.neutral09, // received bubble

        surfaceContainerHigh:
            isDark
                ? AppColors.neutral02
                : AppColors.neutral06, // 🔥 TEXT FIELD (dark)
        surfaceContainerLow:
            isDark
                ? AppColors.neutral01
                : AppColors.neutral09, // 🔥 INPUT BAR BG (dark)

        onSurface:
            isDark
                ? AppColors.neutral07
                : AppColors.neutral02, // hint + cursor color
      ),
      shape: BorderRadius.only(
        topLeft: Radius.circular(18.radiusMultiplier),
        topRight: Radius.circular(18.radiusMultiplier),
        bottomLeft: Radius.circular(18.radiusMultiplier),
        bottomRight: Radius.circular(
          3.radiusMultiplier,
        ), // Small corner for WhatsApp tail effect
      ),
    );
  }
}

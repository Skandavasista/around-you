import 'package:around_you/app/domain/app_cubit.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/create_post/domain/create_post_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/shared/widgets/date_range_popup/domain/date_range_popup_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RootBlocInjection extends StatelessWidget {
  final Widget child;
  const RootBlocInjection({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => AppCubit()),

        BlocProvider(create: (context) => UserCubit()),

        BlocProvider(create: (context) => OnboardingCubit()),
        BlocProvider(create: (context) => CreatePostCubit()),
        BlocProvider(create: (context) => HomeCubit()),
        BlocProvider(create: (context) => DateRangeCubit()),
        BlocProvider(create: (context) => ChatCubit()),
        BlocProvider(create: (context) => ProfileCubit()),
        BlocProvider(create: (context) => BottomNavigationCubit()),
      ],
      child: child,
    );
  }
}

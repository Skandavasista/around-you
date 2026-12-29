import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/dialog/app_dialog.dart';
import 'package:around_you/shared/widgets/quick_edit_profile_widgets.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EditProfile extends StatelessWidget {
  const EditProfile({super.key});

  static const _interests = <String>[
    'Fashion and Style', 'Food and Drink', 'Tech', 'Fitness and Recreation',
    'Sports', 'Education', 'Home and Living', 'Going Out', 'StayingIn',
    'Traveling', 'Nature and Outdoors', 'Pets', 'Yoga and Meditation',
    'Movies and TV', 'Music', 'Gaming', 'Entertainment', 'Volunteering',
    'Values and Traits', 'Fitness and Wellness',
  ];

  Future<void> _editGender(BuildContext context, ProfileCubit cubit,
      ProfileState state, QuickEditColors colors) async {
    final options = [
      LocaleKeys.males.tr(),
      LocaleKeys.females.tr(),
      LocaleKeys.others.tr(),
    ];
    final current = state.genderController.value.text;
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        title: Text('Your Gender', style: CustomTextStyle.body1B(color: colors.foreground)),
        children: [
          for (final option in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, option),
              child: Row(
                children: [
                  Expanded(child: Text(option, style: CustomTextStyle.body2M(color: colors.foreground))),
                  if (option == current) Icon(Icons.check_circle, color: colors.accent),
                ],
              ),
            ),
        ],
      ),
    );
    if (context.mounted && selected != null) cubit.onGenderChanged(selected);
  }

  void _editLocation(BuildContext context, ProfileState state, QuickEditColors colors) {
    if (state.location) {
      AppRoutes.appRouter.push(Routes.searchPlace, extra: true);
      return;
    }
    // Keep the existing restrictions and server-supplied reason.
    showDialog(
      context: context,
      builder: (dialogContext) => AppDialog(
        backgroundColor: colors.isDark ? AppColors.neutral01 : AppColors.neutral09,
        width: 300.widthMultiplier,
        dialogTitle: 'Location Update Rule',
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'You can update your location only 3 times in a year, with at least 5 days between updates.',
                style: CustomTextStyle.body2R(color: colors.foreground),
              ),
              const SizedBox(height: 16),
              Text(state.locationReason, style: CustomTextStyle.body2R(color: colors.foreground)),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text('OK', style: TextStyle(color: colors.accent)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProfileCubit>();
    final colors = QuickEditColors(context.isDarkMode);
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        context.read<ProfileCubit>().getLocation();
        context.read<HomeCubit>().roleBasedAccess(isUserProfileNeedToCall: false);
      },
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: colors.background,
          foregroundColor: colors.foreground,
          title: Text('Edit Profile', style: CustomTextStyle.body1B(color: colors.foreground)),
        ),
        body: SafeArea(
          top: false,
          child: BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, state) {
              final photoNotReady = state.selectedProfilePicPath.isNotEmpty &&
                  !state.selectedProfilePicPath.contains('http') &&
                  (state.createPostApiStatus != ApiStatus.success ||
                      state.adultContentApiStatus != ApiStatus.success);
              final disabled = state.containAdultContent ||
                  state.profilePhotoScanPending ||
                  state.updateProfile.isLoading ||
                  photoNotReady ||
                  state.selectedInterest.length < 3;
              final status = state.profilePhotoScanPending
                  ? 'Uploading and checking photo…'
                  : photoNotReady
                      ? 'Photo not ready. Tap the photo to try again.'
                      : state.selectedInterest.length < 3
                          ? 'Select at least 3 interests to continue.'
                          : null;
              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          QuickEditAvatar(
                            colors: colors,
                            photoPath: state.selectedProfilePicPath,
                            onChange: () => cubit.pickImage(isUserPost: true),
                            onRemove: () => cubit.removeProfilePic(),
                          ),
                          QuickEditControllerRow(
                            colors: colors,
                            controller: state.nameController.value,
                            icon: Icons.person_outline,
                            label: 'Your Name',
                            error: state.nameController.error,
                            onTap: () => showQuickEditText(
                              context,
                              colors: colors,
                              label: 'Your Name',
                              controller: state.nameController.value,
                              keyboardType: TextInputType.name,
                              capitalization: TextCapitalization.words,
                              onChanged: (_) => cubit.onNameChanged(),
                            ),
                          ),
                          QuickEditControllerRow(
                            colors: colors,
                            controller: state.genderController.value,
                            icon: Icons.wc_outlined,
                            label: 'Your Gender',
                            error: state.genderController.error,
                            onTap: () => _editGender(context, cubit, state, colors),
                          ),
                          QuickEditControllerRow(
                            colors: colors,
                            controller: state.dobController.value,
                            icon: Icons.calendar_today_outlined,
                            label: 'Birthday',
                            error: state.dobController.error,
                            onTap: () => cubit.onDobTapped(),
                          ),
                          QuickEditControllerRow(
                            colors: colors,
                            controller: state.usernameController.value,
                            icon: Icons.alternate_email,
                            label: LocaleKeys.username.tr(),
                            locked: true,
                            error: state.usernameController.error,
                          ),
                          QuickEditControllerRow(
                            colors: colors,
                            controller: state.locationController.value,
                            icon: Icons.location_on_outlined,
                            label: 'Location',
                            maxLines: 3,
                            onTap: () => _editLocation(context, state, colors),
                          ),
                          _QuickEditInterests(
                            colors: colors,
                            options: _interests,
                            selected: _interests.where(state.selectedInterest.contains).toSet(),
                            onToggle: (interest) => cubit.onSelectedInterest(interest),
                          ),
                        ],
                      ),
                    ),
                  ),
                  QuickEditSaveBar(
                    colors: colors,
                    disabled: disabled,
                    loading: state.updateProfile.isLoading || state.profilePhotoScanPending,
                    status: status,
                    onSave: () => cubit.updateProfile(),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _QuickEditInterests extends StatefulWidget {
  const _QuickEditInterests({
    required this.colors,
    required this.options,
    required this.selected,
    required this.onToggle,
  });
  final QuickEditColors colors;
  final List<String> options;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  State<_QuickEditInterests> createState() => _QuickEditInterestsState();
}

class _QuickEditInterestsState extends State<_QuickEditInterests> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final selected = widget.selected;
    final visible = _expanded
        ? widget.options
        : widget.options.where(selected.contains).take(6).toList();
    final hidden = selected.length - visible.length;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_offer_outlined, color: c.accent, size: 22),
              const SizedBox(width: 10),
              Expanded(child: Text('Interests', style: CustomTextStyle.body2SemiBold(color: c.foreground))),
              TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                style: TextButton.styleFrom(foregroundColor: c.accent),
                child: Text(_expanded ? 'Show less' : 'Edit Interests'),
              ),
            ],
          ),
          Text('${selected.length} selected · Select at least 3 interests',
              style: CustomTextStyle.body3R(color: c.muted)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              for (final interest in visible)
                FilterChip(
                  label: Text(interest),
                  selected: selected.contains(interest),
                  onSelected: (_) => widget.onToggle(interest),
                  showCheckmark: true,
                  checkmarkColor: Colors.white,
                  selectedColor: c.primary,
                  backgroundColor: c.surface,
                  side: BorderSide(color: selected.contains(interest) ? c.primary : c.divider),
                  labelStyle: CustomTextStyle.body3R(
                    color: selected.contains(interest) ? Colors.white : c.foreground,
                  ),
                  shape: const StadiumBorder(),
                ),
              if (!_expanded && hidden > 0)
                ActionChip(
                  label: Text('+$hidden more', style: TextStyle(color: c.accent)),
                  backgroundColor: c.surface,
                  side: BorderSide(color: c.divider),
                  onPressed: () => setState(() => _expanded = true),
                  shape: const StadiumBorder(),
                ),
              if (!_expanded && visible.isEmpty)
                ActionChip(
                  label: Text('Choose interests', style: TextStyle(color: c.accent)),
                  onPressed: () => setState(() => _expanded = true),
                  backgroundColor: c.surface,
                  side: BorderSide(color: c.divider),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

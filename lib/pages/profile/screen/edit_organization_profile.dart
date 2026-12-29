import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/organization/organization_verification_dialogs.dart';
import 'package:around_you/shared/widgets/quick_edit_profile_widgets.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geocoding/geocoding.dart';
import 'package:url_launcher/url_launcher.dart';

/// Support inbox for location-change requests (same domain as aroundyou.co.in).
const String _kOrganizationLocationSupportEmail = 'support@aroundyou.co.in';

class EditOrganizationBasicDetail extends StatefulWidget {
  const EditOrganizationBasicDetail({super.key});

  @override
  State<EditOrganizationBasicDetail> createState() =>
      _EditOrganizationBasicDetailState();
}

class _EditOrganizationBasicDetailState
    extends State<EditOrganizationBasicDetail> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HomeCubit>().fetchOrgVerifiedStatus();
    });
  }

  Future<void> _openLocationUpdateMail(BuildContext context) async {
    final profileState = context.read<ProfileCubit>().state;
    final orgName = profileState.companyName.value.text.trim();
    final handle = profileState.companyHandle.value.text.trim();
    final email = profileState.companyEmail.value.text.trim();

    final body =
        'Hello Around You team,\n\n'
        'I would like to request an update to my organization’s registered map location.\n\n'
        'Please find my account details below:\n'
        '- Organization name: ${orgName.isEmpty ? '(not filled)' : orgName}\n'
        '- Organization handle: ${handle.isEmpty ? '(not filled)' : handle}\n'
        '- Account email: ${email.isEmpty ? '(not filled)' : email}\n\n'
        'Describe the correct address or location you need on the map:\n\n\n'
        'Thank you.';

    const subject = 'Request: update organization location';
    // Use encodeComponent (%20 for spaces). queryParameters uses + for spaces,
    // which many mail apps show literally in the body.
    final uri = Uri(
      scheme: 'mailto',
      path: _kOrganizationLocationSupportEmail,
      query:
          'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        AppSnackBar.show(text: 'Could not open your email app.');
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.show(text: 'Could not open your email app.');
      }
    }
  }

  Future<void> _showUpdateLocationConfirmation(BuildContext context) async {
    final isDark = context.isDarkModeOn;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.radiusMultiplier),
          ),
          title: Text(
            'Update organization location?',
            style: CustomTextStyle.body1B(
              color: isDark ? AppColors.neutral09 : AppColors.neutral01,
            ),
          ),
          content: Text(
            'Changing your registered address updates how your organization appears on the map and in local discovery. '
            'Customers rely on this pin to find your premises, so it should match your real-world location. '
            'Are you sure you want to continue and update your location?',
            style: CustomTextStyle.body3R(
              color: isDark ? AppColors.neutral07 : AppColors.neutral05,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Cancel',
                style: CustomTextStyle.body3M(color: AppColors.neutral05),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Continue',
                style: CustomTextStyle.body3M(color: AppColors.primary01),
              ),
            ),
          ],
        );
      },
    );
    if (!context.mounted || confirmed != true) {
      return;
    }
    await _openLocationUpdateMail(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = QuickEditColors(context.isDarkModeOn);
    final cubit = context.read<ProfileCubit>();

    return Scaffold(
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
            final profiles = state.organizationEditModel?.profile;
            final organization = profiles == null || profiles.isEmpty
                ? null
                : profiles.first;
            final disabled = state.containAdultContent ||
                state.profilePhotoScanPending ||
                state.updateProfile.isLoading;
            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BlocBuilder<HomeCubit, HomeState>(
                          buildWhen: (p, c) =>
                              p.orgIsVerified != c.orgIsVerified ||
                              p.orgVerifiedApiStatus != c.orgVerifiedApiStatus,
                          builder: (context, homeState) {
                            if (homeState.orgVerifiedApiStatus != ApiStatus.success ||
                                homeState.orgIsVerified != false) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 4, bottom: 12),
                              child: Material(
                                color: colors.verificationSurface,
                                borderRadius: BorderRadius.circular(15),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(15),
                                  onTap: () =>
                                      OrganizationVerificationDialogs.showVerifiedBadgeRequestDialog(
                                    context,
                                    orgName: state.companyName.value.text.trim(),
                                    handle: state.companyHandle.value.text.trim(),
                                    email: state.companyEmail.value.text.trim(),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        Icon(Icons.verified_user_outlined, color: colors.accent, size: 26),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text('Get verified', style: CustomTextStyle.body2SemiBold(color: colors.foreground)),
                                              const SizedBox(height: 4),
                                              Text('Build trust on Around You.', style: CustomTextStyle.body3R(color: colors.muted)),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text('Verify now', style: CustomTextStyle.body3M(color: colors.accent)),
                                        Icon(Icons.chevron_right, color: colors.accent, size: 18),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        QuickEditAvatar(
                          colors: colors,
                          photoPath: state.selectedProfilePicPath,
                          onChange: () => cubit.pickImage(isOrgsPost: true),
                          onRemove: () => cubit.removeProfilePic(),
                        ),
                        QuickEditControllerRow(
                          colors: colors,
                          controller: state.companyName.value,
                          icon: Icons.storefront_outlined,
                          label: 'Organization Name',
                          onTap: () => showQuickEditText(
                            context,
                            colors: colors,
                            label: 'Organization Name',
                            controller: state.companyName.value,
                            capitalization: TextCapitalization.words,
                          ),
                        ),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: state.companyPhoneNumber.value,
                          builder: (context, phone, child) => QuickEditControllerRow(
                            colors: colors,
                            controller: state.companyPhoneNumber.value,
                            icon: Icons.phone_outlined,
                            label: 'Phone Number (Optional)',
                            emptyText: 'Optional',
                            error: phone.text.trim().isEmpty ? null : state.companyPhoneNumber.error,
                            onTap: () => showQuickEditText(
                              context,
                              colors: colors,
                              label: 'Phone Number (Optional)',
                              controller: state.companyPhoneNumber.value,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                LengthLimitingTextInputFormatter(10),
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                            ),
                          ),
                        ),
                        QuickEditControllerRow(
                          colors: colors,
                          controller: state.companyEmail.value,
                          icon: Icons.mail_outline,
                          label: 'Email',
                          locked: true,
                        ),
                        QuickEditControllerRow(
                          colors: colors,
                          controller: state.companyHandle.value,
                          icon: Icons.alternate_email,
                          label: 'Organization Handle',
                          locked: true,
                          error: state.companyHandle.error,
                        ),
                        _OrganizationLocationRow(
                          key: ValueKey((
                            organization?.organizationId,
                            organization?.registeredLocation,
                            organization?.latitude,
                            organization?.longitude,
                          )),
                          colors: colors,
                          registeredLocation: organization?.registeredLocation,
                          latitude: organization?.latitude,
                          longitude: organization?.longitude,
                        ),
                        QuickEditControllerRow(
                          colors: colors,
                          controller: state.companyBio.value,
                          icon: Icons.description_outlined,
                          label: 'About your organization',
                          maxLines: 3,
                          onTap: () => showQuickEditText(
                            context,
                            colors: colors,
                            label: 'About your organization',
                            controller: state.companyBio.value,
                            keyboardType: TextInputType.multiline,
                            maxLines: 6,
                          ),
                        ),
                        QuickEditRow(
                          colors: colors,
                          icon: Icons.location_on_outlined,
                          label: 'Location',
                          value: 'Edit Location',
                          onTap: () => _showUpdateLocationConfirmation(context),
                        ),
                      ],
                    ),
                  ),
                ),
                QuickEditSaveBar(
                  colors: colors,
                  disabled: disabled,
                  loading: state.updateProfile.isLoading || state.profilePhotoScanPending,
                  status: state.profilePhotoScanPending ? 'Uploading and checking photo…' : null,
                  onSave: () => cubit.updateOrganizationProfile(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}


/// Resolve registered coordinates once per organization/location, not on
/// every Bloc rebuild. No device location or location permission is used.
class _OrganizationLocationRow extends StatefulWidget {
  const _OrganizationLocationRow({
    super.key,
    required this.colors,
    required this.registeredLocation,
    required this.latitude,
    required this.longitude,
  });

  final QuickEditColors colors;
  final String? registeredLocation;
  final double? latitude;
  final double? longitude;

  @override
  State<_OrganizationLocationRow> createState() =>
      _OrganizationLocationRowState();
}

class _OrganizationLocationRowState extends State<_OrganizationLocationRow> {
  late final Future<String> _location;

  @override
  void initState() {
    super.initState();
    _location = _resolveLocation();
  }

  Future<String> _resolveLocation() async {
    final address = widget.registeredLocation?.trim() ?? '';
    if (address.isNotEmpty) return address;

    final lat = widget.latitude;
    final lng = widget.longitude;
    if (lat == null || lng == null ||
        !lat.isFinite || !lng.isFinite ||
        lat.abs() > 90 || lng.abs() > 180) {
      return 'Not available';
    }

    final coordinates = '$lat, $lng';
    try {
      final places = await placemarkFromCoordinates(lat, lng)
          .timeout(const Duration(seconds: 12));
      if (places.isNotEmpty) {
        final place = places.first;
        final seen = <String>{};
        final parts = [
          place.street,
          place.subLocality,
          place.locality,
          place.administrativeArea,
          place.postalCode,
          place.country,
        ].whereType<String>().map((part) => part.trim()).where(
          (part) => part.isNotEmpty && seen.add(part.toLowerCase()),
        ).toList();
        if (parts.isNotEmpty) return parts.join(', ');
      }
    } catch (error) {
      debugPrint('[ORG_LOCATION] geocoding failed: ${error.runtimeType}');
    }
    return 'Coordinates: $coordinates';
  }

  @override
  Widget build(BuildContext context) {
    final registered = widget.registeredLocation?.trim() ?? '';
    return FutureBuilder<String>(
      future: _location,
      builder: (context, snapshot) => QuickEditRow(
        colors: widget.colors,
        icon: Icons.location_on_outlined,
        label: 'Organization Location',
        value: registered.isNotEmpty
            ? registered
            : snapshot.data ??
                (snapshot.connectionState == ConnectionState.done
                    ? 'Not available'
                    : 'Finding address…'),
        locked: true,
        maxLines: 4,
      ),
    );
  }
}

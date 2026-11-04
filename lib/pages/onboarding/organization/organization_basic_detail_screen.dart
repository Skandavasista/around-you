import 'dart:async';

import 'package:around_you/constants/constants.dart';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/create_post/screen/google_maps_search.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
import 'package:around_you/pages/onboarding/widget/name_availability_icon.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/dropdown/app_dropdown.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/shared/widgets/organization/organization_verification_dialogs.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:google_places_flutter/model/prediction.dart';
import 'package:shimmer/shimmer.dart';

bool _isOrgDetailWithinIndia(double lat, double lon) {
  const latMin = 8.0667, latMax = 37.1000;
  const lonMin = 68.1167, lonMax = 97.4167;
  return lat >= latMin && lat <= latMax && lon >= lonMin && lon <= lonMax;
}

class OrganizationBasicDetailScreen1 extends StatefulWidget {
  const OrganizationBasicDetailScreen1({super.key});

  @override
  State<OrganizationBasicDetailScreen1> createState() =>
      _OrganizationBasicDetailScreen1State();
}

class _OrganizationBasicDetailScreen1State
    extends State<OrganizationBasicDetailScreen1> {
  late final FocusNode _orgPlaceFocusNode;
  late final TextEditingController _manualOrgAddressController;
  late final String _googleMapsApiKey;
  Timer? _manualGeocodeDebounce;
  bool _manualAddressEntryEnabled = false;

  @override
  void initState() {
    super.initState();
    _orgPlaceFocusNode = FocusNode();
    _manualOrgAddressController = TextEditingController();
    _googleMapsApiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
    context.read<OnboardingCubit>().saveEmail();
    saveRoute();
  }

  @override
  void dispose() {
    _manualGeocodeDebounce?.cancel();
    _manualOrgAddressController.dispose();
    _orgPlaceFocusNode.dispose();
    super.dispose();
  }

  void _scheduleManualAddressGeocode(OnboardingCubit cubit) {
    _manualGeocodeDebounce?.cancel();
    _manualGeocodeDebounce = Timer(const Duration(milliseconds: 900), () {
      if (!mounted || !_manualAddressEntryEnabled) return;
      cubit.geocodeManualOrganizationAddress(_manualOrgAddressController.text);
    });
  }

  void _showVerifiedBadgeRequestDialog() {
    final s = context.read<OnboardingCubit>().state;
    OrganizationVerificationDialogs.showVerifiedBadgeRequestDialog(
      context,
      orgName: s.companyName.value.text.trim(),
      handle: s.companyHandle.value.text.trim(),
      email: s.companyEmail.value.text.trim(),
    );
  }

  void saveRoute() async {
    context.read<UserCubit>().saveUserLastScreenRoutes(
      Routes.organizationScreen1,
    );
  }

  @override
  Widget build(BuildContext context) {
    final OnboardingCubit onboardingCubit = context.read<OnboardingCubit>();
    final isDark = context.isDarkModeOn;
    final companyTypeIndex = [
      'Shopping and Lifestyle',
      'Food and Beverage',
      'Health and Beauty',
      'Home and Livings',
      'Education and Training',
      kOrganizationTypeRealEstateAndPg,
      'Automotive',
      'Technology and IT',
      'Travel and Tourism',
      'Sports and Outdoor',
      'Arts and Entertainment',
      'Pet Care and Animal Care',
      'Non - Profit and Community',
      'Events and Exhibitions',
      'Fitness and Recreation',
      'Others',
    ];
    // final companyListIndex = [
    //   'Digital Marketing Specialist',
    //   'Social Media Manager ',
    //   'Brand Strategist',
    //   'Product Manager',
    //   'Co-Founder',
    //   'Founder & CEO',
    // ];

    return Scaffold(
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: Padding(
          padding: EdgeInsets.all(20.widthMultiplier),
          child: BlocBuilder<OnboardingCubit, OnboardingState>(
            builder: (context, state) {
              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          32.toVerticalSizedBox,
                          Center(
                            child: Text(
                              "We would love to know about your organization.",
                              style: CustomTextStyle.heading2B(),
                            ),
                          ),

                          16.toVerticalSizedBox,
                          // Centred under the avatar. The Row is mainAxisSize.min inside a
                          // crossAxisAlignment.start Column, so without this it sits hard
                          // against the left edge. Align wraps the GestureDetector rather
                          // than widening the Row, which would make the whole row width a
                          // tap target that removes the photo with no confirmation.
                          Align(
                            alignment: Alignment.center,
                            child: GestureDetector(
                              onTap: () {
                                onboardingCubit.pickImage(isOrgsPost: true);
                              },
                              child: Stack(
                                children: [
                                  Center(
                                    child: Container(
                                      height: 120.widthMultiplier,
                                      width: 120.widthMultiplier,
                                      padding: EdgeInsets.only(
                                        top:
                                            state.selectedProfilePicPath.isEmpty
                                                ? 30.heightMultiplier
                                                : 0,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.neutral06,
                                        shape: BoxShape.circle,
                                      ),
                                      child:
                                          state.selectedProfilePicPath.isEmpty
                                              ? ImageLoader.assetSvg(
                                                ImagePath.profileIcon,
                                              )
                                              : ClipRRect(
                                                borderRadius: BorderRadius.circular(
                                                  100.radiusMultiplier,
                                                ),
                                                child: ImageLoader.file(
                                                  state.selectedProfilePicPath,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 70.widthMultiplier,
                                    left: 80.widthMultiplier,
                                    right: 0,
                                    child: Container(
                                      padding: EdgeInsets.all(12.widthMultiplier),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary01,
                                        shape: BoxShape.circle,
                                      ),
                                      child: ImageLoader.assetSvg(ImagePath.edit),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (state.selectedProfilePicPath.isNotEmpty) ...[
                            8.toVerticalSizedBox,
                            Center(
                              child: GestureDetector(
                                onTap: () => onboardingCubit.removeProfilePic(),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.close,
                                      size: 16,
                                      color: AppColors.primary01,
                                    ),
                                    4.toHorizontalSizedBox,
                                    Text(
                                      "Remove photo",
                                      style: CustomTextStyle.body3R(
                                        color: AppColors.primary01,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          30.toVerticalSizedBox,
                          CustomTextFieldWithLabel(
                            controller: state.companyName.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            hint: 'Organization Name',
                            textCapitalization: TextCapitalization.words,
                            controllerTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),

                            onChanged: (value) {
                              onboardingCubit.onCompanyNameChanged();
                            },
                            fillcolor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            hintTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                          ),

                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 24.heightMultiplier,
                            ),
                            child: CustomTextFieldWithLabel(
                              controller: state.companyPhoneNumber.value,
                              errorText: state.companyPhoneNumber.value.text.trim().isEmpty
                               ? null
                              : state.companyPhoneNumber.error,
                              contentPadding: EdgeInsets.all(16.heightMultiplier),
                              controllerTextStyle: CustomTextStyle.body2B(
                                color:
                                    isDark
                                        ? AppColors.neutral07
                                        : AppColors.neutral05,
                              ),
                              disableBorder: true,
                              hint: 'Phone Number (Optional)',
                              inputType: TextInputType.phone,

                              inputFormatters: [
                                LengthLimitingTextInputFormatter(10),
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (value) {
                                onboardingCubit.onCompanyPhoneNumberChanged();
                              },
                              fillcolor:
                                  isDark
                                      ? AppColors.neutral01
                                      : AppColors.neutral07,
                              hintTextStyle: CustomTextStyle.body2B(
                                color:
                                    isDark
                                        ? AppColors.neutral07
                                        : AppColors.neutral05,
                              ),
                            ),
                          ),
                          CustomTextFieldWithLabel(
                            controller: state.companyEmail.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            readOnly: true,
                            disableFillColor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            hint: 'Email',
                            controllerTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),

                            onChanged: (value) {
                              onboardingCubit.onCompanyEmailChanged();
                            },
                            fillcolor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            hintTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                          ),
                          24.toVerticalSizedBox,
                          CustomTextFieldWithLabel(
                            controller: state.companyHandle.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            hint: 'Organization Handle',
                            errorText: state.companyHandle.error,
                            suffix: NameAvailabilityIcon(state.nameAvailability),
                            controllerTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),

                            onChanged: (value) {
                              onboardingCubit.onCompanyhandleChanged();
                            },
                            fillcolor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            hintTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                          ),
                          if (state.suggestUserNameApiStatus.isLoading) ...[
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Shimmer.fromColors(
                                baseColor: AppColors.neutral11.withOpacity(0.5),
                                highlightColor: Colors.grey.shade100,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: List.generate(
                                    3,
                                    (index) => Container(
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      height: 36.heightMultiplier,
                                      width: 150.widthMultiplier,

                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (state.suggestUserNameApiStatus.isSuccess) ...[
                            ...List.generate(
                              (state.suggestUserNameModel?.suggestions?.length ??
                                          0) >
                                      3
                                  ? 3
                                  : (state
                                          .suggestUserNameModel
                                          ?.suggestions
                                          ?.length ??
                                      0),
                              (index) => Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: 8.widthMultiplier,
                                ),
                                child: GestureDetector(
                                  onTap: () {
                                    onboardingCubit.onSuggestCompanyHandleTapped(
                                      state
                                              .suggestUserNameModel
                                              ?.suggestions?[index] ??
                                          "",
                                    );
                                  },
                                  child: Text(
                                    state
                                            .suggestUserNameModel
                                            ?.suggestions?[index] ??
                                        "",
                                    style: CustomTextStyle.body2M(),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 24.heightMultiplier,
                            ),
                            child: AppDropdown(
                              iconColor:
                                  isDark
                                      ? AppColors.neutral09
                                      : AppColors.neutral01,
                              hintText: 'Company type',
                              borderColor:
                                  isDark
                                      ? AppColors.neutral09
                                      : Colors.transparent,

                              list: companyTypeIndex,
                              selectedValue:
                                  state.companyType.value.isEmpty
                                      ? null
                                      : state.companyType.value,
                              callback: (dynamic value) {
                                onboardingCubit.onCompanyTypeChanged(
                                  value,
                                  companyTypeIndex.indexOf(value),
                                );
                              },
                              fillColor:
                                  isDark
                                      ? AppColors.neutral01
                                      : AppColors.neutral07,
                              hintTextStyle: CustomTextStyle.body2B(
                                color:
                                    isDark
                                        ? AppColors.neutral07
                                        : AppColors.neutral05,
                              ),
                            ),
                          ),
                          CustomTextFieldWithLabel(
                            controller: state.companyBio.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            hint: 'Bio...',
                            maxLines: 6,
                            controllerTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),

                            onChanged: (value) {
                              onboardingCubit.onCompanyBioChanged();
                            },
                            fillcolor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            hintTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                          ),
                          24.toVerticalSizedBox,
                          // if (state.companyType.value !=
                          //     kOrganizationTypeRealEstateAndPg) ...[
                          Text(
                            'Organization location',
                            style: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                          ),
                          8.toVerticalSizedBox,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  FocusScope.of(context).unfocus();
                                  _orgPlaceFocusNode.requestFocus();
                                },
                                child: GooglePlaceAutoCompleteTextField(
                                  focusNode: _orgPlaceFocusNode,
                                  googleAPIKey: _googleMapsApiKey,
                                  textEditingController:
                                      state.orgPlaceController.value,
                                  isCrossBtnShown: false,
                                  countries: const ['in'],
                                  debounceTime: 800,
                                  isLatLngRequired: true,
                                  maxLines: null,
                                  itemBuilder: (
                                    BuildContext context,
                                    int index,
                                    Prediction prediction,
                                  ) {
                                    return Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12.widthMultiplier,
                                        vertical: 10.heightMultiplier,
                                      ),
                                      child: Text(
                                        prediction.description ?? '',
                                        style: CustomTextStyle.body3R(
                                          color:
                                              isDark
                                                  ? AppColors.neutral09
                                                  : AppColors.neutral01,
                                        ),
                                        maxLines: null,
                                        overflow: TextOverflow.visible,
                                        softWrap: true,
                                      ),
                                    );
                                  },
                                  boxDecoration: BoxDecoration(
                                    color:
                                        isDark
                                            ? AppColors.neutral01
                                            : AppColors.neutral09,
                                    borderRadius: BorderRadius.circular(
                                      12.radiusMultiplier,
                                    ),
                                  ),
                                  itemClick: (Prediction place) {
                                    onboardingCubit.onOrgPlaceControllerChanged(
                                      place.description ?? '',
                                    );
                                    FocusScope.of(context).unfocus();
                                  },
                                  getPlaceDetailWithLatLng: (place) {
                                    final lat = double.tryParse(place.lat ?? '');
                                    final lng = double.tryParse(place.lng ?? '');
                                    final name = place.description;
                                    if (lat == null || lng == null) {
                                      return;
                                    }
                                    if (!_isOrgDetailWithinIndia(lat, lng)) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Please select a location within India.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    onboardingCubit.onOrgLocationSelected(
                                      LatLng(lat, lng),
                                    );
                                    onboardingCubit.onOrgPlaceControllerChanged(
                                      name ?? '',
                                    );
                                    // Runs after itemClick's unfocus: the package fetches place
                                    // details asynchronously and rebuilds the field, bringing the
                                    // keyboard back. Dismiss once the frame settles. Tapping the
                                    // field still reopens it as normal.
                                    WidgetsBinding.instance.addPostFrameCallback((_) {
                                      FocusManager.instance.primaryFocus?.unfocus();
                                    });
                                  },
                                  inputDecoration: InputDecoration(
                                    filled: true,
                                    prefixIcon: Icon(
                                      Icons.search,
                                      color:
                                          isDark
                                              ? AppColors.neutral09
                                              : AppColors.neutral01,
                                      size: 22,
                                    ),
                                    fillColor:
                                        isDark
                                            ? AppColors.neutral01
                                            : AppColors.neutral09,
                                    hintText:
                                        'Search place (e.g. Mysore Palace Mysore)',
                                    hintMaxLines: 2,
                                    hintStyle: CustomTextStyle.body3R(
                                      color: AppColors.neutral05,
                                    ),
                                    contentPadding: EdgeInsets.all(
                                      16.heightMultiplier,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        20.radiusMultiplier,
                                      ),
                                      borderSide: BorderSide(
                                        color:
                                            isDark
                                                ? AppColors.neutral08
                                                : AppColors.neutral03,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              8.toVerticalSizedBox,
                              Align(
                                alignment: Alignment.centerRight,
                                child: AppClickable(
                                  onPressed: () async {
                                    await onboardingCubit
                                        .fillOrgSearchWithCurrentLocation();
                                  },
                                  child: Text(
                                    'Fetch current location',
                                    style: CustomTextStyle.body3M(
                                      color: AppColors.primary01,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          8.toVerticalSizedBox,
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Checkbox(
                                value: _manualAddressEntryEnabled,
                                activeColor: AppColors.primary01,
                                onChanged: (value) {
                                  setState(() {
                                    _manualAddressEntryEnabled = value ?? false;
                                    if (!_manualAddressEntryEnabled) {
                                      _manualGeocodeDebounce?.cancel();
                                    }
                                  });
                                },
                              ),
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    top: 16.heightMultiplier,
                                  ),
                                  child: Text(
                                    'Place not in search? Enter address manually',
                                    style: CustomTextStyle.body4R(
                                      color:
                                          isDark
                                              ? AppColors.neutral09
                                              : AppColors.neutral10,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_manualAddressEntryEnabled) ...[
                            12.toVerticalSizedBox,
                            CustomTextFieldWithLabel(
                              controller: _manualOrgAddressController,
                              contentPadding: EdgeInsets.all(16.heightMultiplier),
                              disableBorder: true,
                              hint:
                                  'Enter your full address (area, city, PIN). We locate it in the background.',
                              maxLines: 1,
                              controllerTextStyle: CustomTextStyle.body2B(
                                color:
                                    isDark
                                        ? AppColors.neutral07
                                        : AppColors.neutral05,
                              ),
                              onChanged: (_) {
                                _scheduleManualAddressGeocode(onboardingCubit);
                              },
                              fillcolor:
                                  isDark
                                      ? AppColors.neutral01
                                      : AppColors.neutral07,
                              hintTextStyle: CustomTextStyle.body2B(
                                color:
                                    isDark
                                        ? AppColors.neutral07
                                        : AppColors.neutral05,
                              ),
                            ),
                            if (state.manualOrgGeocodeLoading) ...[
                              8.toVerticalSizedBox,
                              Row(
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary01,
                                    ),
                                  ),
                                  SizedBox(width: 10.widthMultiplier),
                                  Text(
                                    'Finding location…',
                                    style: CustomTextStyle.body4R(
                                      color:
                                          isDark
                                              ? AppColors.neutral05
                                              : AppColors.neutral04,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                          8.toVerticalSizedBox,
                          SizedBox(
                            height: 300.heightMultiplier,
                            width: double.infinity,
                            child: _OrganizationOnboardingMap(
                              position:
                                  state.orgSelectedLocation ??
                                  const LatLng(12.9629, 77.5775),
                            ),
                          ),
                          8.toVerticalSizedBox,
                          Text(
                            'Your posts will be visible to users within a 20 km radius of your business location. Users who come within this 20 km range will also be able to see your posts',
                            style: CustomTextStyle.body4R(
                              color: AppColors.primary01,
                            ),
                          ),
                          // ],
                          // 24.toVerticalSizedBox,
                          // CustomTextFieldWithLabel(
                          //   controller: state.companyWebsiteUrl.value,
                          //   contentPadding: EdgeInsets.all(16.heightMultiplier),
                          //   disableBorder: true,
                          //   hint: 'Organization Website Url',
                          //   errorText: state.companyWebsiteUrl.error,

                          //   onChanged: (value) {
                          //     onboardingCubit.onCompanyWebSiteChanged();
                          //   },
                          //   fillcolor:
                          //       isDark
                          //           ? AppColors.neutral01
                          //           : AppColors.neutral07,
                          //   hintTextStyle: CustomTextStyle.body2B(
                          //     color:
                          //         isDark
                          //             ? AppColors.neutral07
                          //             : AppColors.neutral05,
                          //   ),
                          //   controllerTextStyle: CustomTextStyle.body2B(
                          //     color:
                          //         isDark
                          //             ? AppColors.neutral07
                          //             : AppColors.neutral05,
                          //   ),
                          // ),
                          // 24.toVerticalSizedBox,
                          // CustomTextFieldWithLabel(
                          //   controller: state.companyContactPersonName.value,
                          //   contentPadding: EdgeInsets.all(16.heightMultiplier),
                          //   disableBorder: true,
                          //   hint: 'Designation  Person Name',
                          //   textCapitalization: TextCapitalization.words,

                          //   onChanged: (value) {
                          //     onboardingCubit.onContactPersonNameChnaged();
                          //   },
                          //   fillcolor:
                          //       isDark
                          //           ? AppColors.neutral01
                          //           : AppColors.neutral07,
                          //   hintTextStyle: CustomTextStyle.body2B(
                          //     color:
                          //         isDark
                          //             ? AppColors.neutral07
                          //             : AppColors.neutral05,
                          //   ),
                          //   controllerTextStyle: CustomTextStyle.body2B(
                          //     color:
                          //         isDark
                          //             ? AppColors.neutral07
                          //             : AppColors.neutral05,
                          //   ),
                          // ),

                          // Padding(
                          //   padding: EdgeInsets.symmetric(
                          //     vertical: 24.heightMultiplier,
                          //   ),
                          //   child: AppDropdown(
                          //     iconColor:
                          //         isDark
                          //             ? AppColors.neutral09
                          //             : AppColors.neutral01,
                          //     borderColor:
                          //         isDark
                          //             ? AppColors.neutral09
                          //             : Colors.transparent,
                          //     hintText: 'Designation Type',

                          //     list: companyListIndex,
                          //     selectedValue:
                          //         state.designationType.value.isEmpty
                          //             ? null
                          //             : state.designationType.value,
                          //     callback: (dynamic value) {
                          //       onboardingCubit.designationTypeChnaged(value);
                          //     },

                          //     fillColor:
                          //         isDark
                          //             ? AppColors.neutral01
                          //             : AppColors.neutral07,
                          //     hintTextStyle: CustomTextStyle.body2B(
                          //       color:
                          //           isDark
                          //               ? AppColors.neutral07
                          //               : AppColors.neutral05,
                          //     ),
                          //   ),
                          // ),
                          24.toVerticalSizedBox,
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      top: 12.heightMultiplier,
                      bottom: 12.heightMultiplier,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: AppClickable(
                        onPressed: _showVerifiedBadgeRequestDialog,
                        child: Text(
                          'To get a verified badge, tap here',
                          style: CustomTextStyle.body4R(
                            color: AppColors.primary01,
                          ).copyWith(
                            decorationColor: AppColors.primary01,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      text: LocaleKeys.continues.tr(),
                      isLoading: state.companyProfileApiStatus.isLoading,
                      // Disable until an organization type is selected (default
                      // index is -1, prevents sending type: 0) AND the handle is
                      // confirmed available.
                      // containAdultContent first: the picture is already
                      // uploaded by the time the check returns, so this is
                      // what stops it becoming the live profile photo.
                      isDisabled:
                          state.containAdultContent ||
                          state.profilePhotoScanPending ||
                          state.companyTypeIndex < 0 ||
                          state.nameAvailability != NameAvailability.available,
                      onPressed: () {
                        onboardingCubit.createCompanyProfile();
                      },
                      buttonType: ButtonType.primary,
                      buttonSize: ButtonSize.large,
                      radius: 24.radiusMultiplier,
                      color: AppColors.secondary02,
                      textStyle: CustomTextStyle.body2SemiBold(
                        color: AppColors.neutral09,
                      ),
                    ),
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

class _OrganizationOnboardingMap extends StatefulWidget {
  const _OrganizationOnboardingMap({required this.position});

  final LatLng position;

  @override
  State<_OrganizationOnboardingMap> createState() =>
      _OrganizationOnboardingMapState();
}

class _OrganizationOnboardingMapState
    extends State<_OrganizationOnboardingMap> {
  GoogleMapController? _controller;
  String? _mapStyleJson;
  bool? _mapStyleLoadedForDark;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = context.isDarkMode;
    if (_mapStyleLoadedForDark == isDark && _mapStyleJson != null) return;
    _loadMapStyleForTheme(isDark);
  }

  Future<void> _loadMapStyleForTheme(bool isDark) async {
    final json = await DefaultAssetBundle.of(context).loadString(
      isDark ? 'assets/map_styles/dark.json' : 'assets/map_styles/light.json',
    );
    if (!mounted) return;
    if (context.isDarkMode != isDark) return;
    setState(() {
      _mapStyleJson = json;
      _mapStyleLoadedForDark = isDark;
    });
  }

  @override
  void didUpdateWidget(covariant _OrganizationOnboardingMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.position != widget.position && _controller != null) {
      _controller!.animateCamera(CameraUpdate.newLatLng(widget.position));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12.widthMultiplier),
      child: GoogleMap(
        style: _mapStyleJson,
        onMapCreated: (c) => _controller = c,
        initialCameraPosition: CameraPosition(
          target: widget.position,
          zoom: 14,
        ),
        onTap: (_) async {
          final cubit = context.read<OnboardingCubit>();
          final start = cubit.state.orgSelectedLocation ?? widget.position;
          await MapSearchWithPlaces.show(
            context: context,
            latlang: start,
            searchMessage: 'Search place (e.g. Mysore Palace Mysore)',
            radius: 500,
            initialSearchText: cubit.state.orgPlaceController.value.text,
            onCommitSelection: (lat, place) {
              cubit.onOrgLocationSelected(lat);
              cubit.onOrgPlaceControllerChanged(place);
            },
          );
        },
        markers: {
          Marker(
            markerId: const MarkerId('org_onboarding'),
            position: widget.position,
          ),
        },
        myLocationButtonEnabled: false,
        compassEnabled: true,
        zoomControlsEnabled: false,
      ),
    );
  }
}

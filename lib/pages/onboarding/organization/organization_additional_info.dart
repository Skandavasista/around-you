// import 'package:around_you/core/api_client/api_client.dart';
// import 'package:around_you/core/user_notifier/user_cubit.dart';
// import 'package:around_you/gen/translation/locale_keys.g.dart';
// import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
// import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
// import 'package:around_you/responsive/app_screen_util.dart';
// import 'package:around_you/router/routes.dart';
// import 'package:around_you/shared/enums/button_size_enum.dart';
// import 'package:around_you/shared/models/custom_button_props_model.dart';
// import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
// import 'package:around_you/shared/widgets/dropdown/app_dropdown.dart';
// import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
// import 'package:around_you/style/constants/app_colors.dart';
// import 'package:around_you/style/constants/custom_text_style.dart';
// import 'package:easy_localization/easy_localization.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';

// class OrganizationAdditionalInfo extends StatefulWidget {
//   const OrganizationAdditionalInfo({super.key});

//   @override
//   State<OrganizationAdditionalInfo> createState() =>
//       _OrganizationAdditionalInfoState();
// }

// class _OrganizationAdditionalInfoState
//     extends State<OrganizationAdditionalInfo> {
//   @override
//   void initState() {
//     super.initState();
//     saveRoute();
//   }

//   void saveRoute() async {
//     context.read<UserCubit>().saveUserLastScreenRoutes(
//       Routes.organizationAdditionalInfo,
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final OnboardingCubit onboardingCubit = context.read<OnboardingCubit>();
//     final companyListIndex = [
//       'Digital Marketing Specialist',
//       'Social Media Manager ',
//       'Brand Strategist',
//       'Product Manager',
//       'Co-Founder',
//       'Founder & CEO',
//     ];
//     return Scaffold(
//       body: Padding(
//         padding: EdgeInsets.all(20.widthMultiplier),
//         child: BlocBuilder<OnboardingCubit, OnboardingState>(
//           builder: (context, state) {
//             return Column(
//               children: [
//                 Expanded(
//                   child: SingleChildScrollView(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         32.toVerticalSizedBox,
//                         Center(
//                           child: Text(
//                             "We would love to know about your organization.",
//                             style: CustomTextStyle.heading2B(),
//                           ),
//                         ),

//                         30.toVerticalSizedBox,
//                         CustomTextFieldWithLabel(
//                           controller: state.companyWebsiteUrl.value,
//                           contentPadding: EdgeInsets.all(16.heightMultiplier),
//                           disableBorder: true,
//                           hint: 'Organization Website Url',
//                           errorText: state.companyWebsiteUrl.error,
//                           hintTextStyle: CustomTextStyle.body2B(
//                             color: AppColors.neutral05,
//                           ),
//                           onChanged: (value) {
//                             onboardingCubit.onCompanyWebSiteChanged();
//                           },
//                         ),
//                         24.toVerticalSizedBox,
//                         CustomTextFieldWithLabel(
//                           controller: state.companyContactPersonName.value,
//                           contentPadding: EdgeInsets.all(16.heightMultiplier),
//                           disableBorder: true,
//                           hint: 'Name',
//                           textCapitalization: TextCapitalization.words,

//                           hintTextStyle: CustomTextStyle.body2B(
//                             color: AppColors.neutral05,
//                           ),
//                           onChanged: (value) {
//                             onboardingCubit.onContactPersonNameChnaged();
//                           },
//                         ),

//                         Padding(
//                           padding: EdgeInsets.symmetric(
//                             vertical: 24.heightMultiplier,
//                           ),
//                           child: AppDropdown(
//                             borderColor: Colors.transparent,
//                             hintText: 'Designation Type',
//                             hintTextStyle: CustomTextStyle.body2B(
//                               color: AppColors.neutral05,
//                             ),
//                             list: companyListIndex,
//                             selectedValue:
//                                 state.designationType.value.isEmpty
//                                     ? null
//                                     : state.designationType.value,
//                             callback: (dynamic value) {
//                               onboardingCubit.designationTypeChnaged(value);
//                             },
//                           ),
//                         ),

//                         24.toVerticalSizedBox,
//                       ],
//                     ),
//                   ),
//                 ),
//                 CustomButtonWidget(
//                   props: CustomButtonPropsModel(
//                     text: LocaleKeys.continues.tr(),
//                     isLoading: state.additionalInfoApiStatus.isLoading,
//                     onPressed: () {
//                       onboardingCubit.addAdditionalInfo();
//                     },
//                     buttonType: ButtonType.primary,
//                     buttonSize: ButtonSize.large,
//                     radius: 24.radiusMultiplier,
//                     color: AppColors.secondary02,
//                     textStyle: CustomTextStyle.body1SemiBold(
//                       color: AppColors.neutral09,
//                     ),
//                   ),
//                 ),
//               ],
//             );
//           },
//         ),
//       ),
//     );
//   }
// }

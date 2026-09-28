import 'package:around_you/constants/image_path.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const String kBloggerVerificationSupportInbox = 'support@aroundyou.co.in';

/// Signup + home + edit profile “Become a Verified Blogger” — preview, copy,
/// mailto.
///
/// Deliberately the same shape as OrganizationVerificationDialogs: there is no
/// submit-for-verification endpoint on the API (`/orgs/get_verified_status` is
/// the only verification route the backend exposes at all), so "submitting"
/// means opening the user's mail app with a prefilled message for the team to
/// review by hand — exactly what organizations already do.
abstract final class BloggerVerificationDialogs {
  static Future<void> launchVerificationEmail({
    required BuildContext context,
    String bloggerName = '',
    String handle = '',
    String email = '',
  }) async {
    const subject = 'Request: blogger verified badge';
    final body =
        'Hello Around You team,\n\n'
        'I would like to apply to become a Verified Blogger.\n'
        'Please fill in whichever section applies and delete the other.\n\n'
        '1) I have previous work\n'
        'Here are my profiles for the team to review:\n'
        '• Instagram: \n'
        '• YouTube: \n'
        '• Blog or website: \n'
        '• Other social profiles: \n\n'
        '2) I am new to blogging\n'
        'I have been posting on Around You and would like my profile reviewed:\n'
        '• Link to my Around You profile or posts: \n'
        '• Anything else the team should know: \n\n'
        'Account details on file:\n'
        '- Blogger name: ${bloggerName.isEmpty ? '(as entered on signup)' : bloggerName}\n'
        '- Blogger handle: ${handle.isEmpty ? '(as entered on signup)' : handle}\n'
        '- Account email: ${email.isEmpty ? '(as entered on signup)' : email}\n\n'
        'Thank you.';

    final uri = Uri(
      scheme: 'mailto',
      path: kBloggerVerificationSupportInbox,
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

  static void showListingPreviewDialog(BuildContext context) {
    final isDark = context.isDarkMode;
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        // Taller than the organization dialog's 0.25 because this preview is
        // a 1200x834 card (ratio 1.44) rather than a wide 1024x495 strip — at
        // 0.25 it would be cut off and need scrolling to read.
        final maxH = MediaQuery.sizeOf(ctx).height * 0.42;
        final maxW = MediaQuery.sizeOf(ctx).width * 0.92;
        return Dialog(
          backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.radiusMultiplier),
          ),
          child: SizedBox(
            width: maxW,
            height: maxH,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    12.widthMultiplier,
                    8.heightMultiplier,
                    4.widthMultiplier,
                    8.heightMultiplier,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Around You AI — verified listing',
                          style: CustomTextStyle.body2B(
                            color:
                                isDark
                                    ? AppColors.neutral09
                                    : AppColors.neutral01,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: Icon(
                          Icons.close,
                          color:
                              isDark
                                  ? AppColors.neutral09
                                  : AppColors.neutral01,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      12.widthMultiplier,
                      0,
                      12.widthMultiplier,
                      16.heightMultiplier,
                    ),
                    child: Image.asset(
                      ImagePath.bloggerAiVerifiedListingPreview,
                      fit: BoxFit.contain,
                      width: double.infinity,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static void showVerifiedBadgeRequestDialog(
    BuildContext context, {
    String bloggerName = '',
    String handle = '',
    String email = '',
  }) {
    final isDark = context.isDarkMode;
    final headingColor = isDark ? AppColors.neutral09 : AppColors.neutral01;
    final bodyColor = isDark ? AppColors.neutral07 : AppColors.neutral04;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.radiusMultiplier),
          ),
          title: Text(
            'Want to become a Verified Blogger?',
            style: CustomTextStyle.body1B(color: headingColor),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Section(
                  heading: 'Have previous work?',
                  body:
                      'Share your Instagram, YouTube, blog, or other social '
                      'profiles. Our team will review your work.',
                  headingColor: headingColor,
                  bodyColor: bodyColor,
                ),
                12.toVerticalSizedBox,
                _Section(
                  heading: 'New to blogging?',
                  body:
                      'Start posting useful, genuine content on Around You. '
                      'Once you have enough content, submit your profile for '
                      'verification.',
                  headingColor: headingColor,
                  bodyColor: bodyColor,
                ),
                12.toVerticalSizedBox,
                _Section(
                  heading: 'What do you get when verified?',
                  body:
                      'Your content can be discovered through Around You AI '
                      'when users ask relevant questions.\n\n'
                      'Plus, verified bloggers will be eligible for exclusive '
                      'perks and benefits introduced in the future.',
                  headingColor: headingColor,
                  bodyColor: bodyColor,
                ),
                8.toVerticalSizedBox,
                AppClickable(
                  onPressed: () => showListingPreviewDialog(context),
                  child: Text(
                    'Preview how your listing appears in Around You AI when verified',
                    style: CustomTextStyle.body3R(
                      color: AppColors.primary01,
                      textDecoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancel',
                style: CustomTextStyle.body3M(
                  color: isDark ? AppColors.neutral05 : AppColors.neutral03,
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await launchVerificationEmail(
                  context: context,
                  bloggerName: bloggerName,
                  handle: handle,
                  email: email,
                );
              },
              child: Text(
                'Submit for Verification',
                style: CustomTextStyle.body3M(color: AppColors.primary01),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One headed paragraph of the request dialog.
class _Section extends StatelessWidget {
  const _Section({
    required this.heading,
    required this.body,
    required this.headingColor,
    required this.bodyColor,
  });

  final String heading;
  final String body;
  final Color headingColor;
  final Color bodyColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: CustomTextStyle.body3SemiBold(color: headingColor),
        ),
        4.toVerticalSizedBox,
        Text(body, style: CustomTextStyle.body3R(color: bodyColor)),
      ],
    );
  }
}

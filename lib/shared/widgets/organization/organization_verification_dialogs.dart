import 'package:around_you/constants/image_path.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const String kOrgVerificationSupportInbox = 'support@aroundyou.co.in';

/// Signup + home “Get verified” — preview, copy, mailto.
abstract final class OrganizationVerificationDialogs {
  static Future<void> launchVerificationEmail({
    required BuildContext context,
    String orgName = '',
    String handle = '',
    String email = '',
  }) async {
    const subject = 'Request: organization verified badge';
    final body =
        'Hello Around You team,\n\n'
        'I would like to apply for a verified badge for my organization.\n\n'
        'I understand that I need to share the following for verification:\n'
        '• Business or trade license number\n'
        '• GST registration number\n'
        '• Shop establishment or other relevant registration details\n\n'
        // Mirrors the section shown in the dialog, phrased in the sender's own
        // voice so it reads as part of their request rather than as app copy
        // pasted into an email they are about to send.
        'Promoting an event or exhibition?\n'
        'If this request is for an event or exhibition, I have selected Events '
        'and Exhibitions as my organization type. Once verified, I understand '
        'I will get a verified page for the event or exhibition, helping users '
        'discover and trust it on Around You.\n\n'
        'Account details on file:\n'
        '- Organization name: ${orgName.isEmpty ? '(as entered on signup)' : orgName}\n'
        '- Organization handle: ${handle.isEmpty ? '(as entered on signup)' : handle}\n'
        '- Account email: ${email.isEmpty ? '(as entered on signup)' : email}\n\n'
        'I will include the license, GST, and registration information in my reply or as attachments.\n\n'
        'Thank you.';

    final uri = Uri(
      scheme: 'mailto',
      path: kOrgVerificationSupportInbox,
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
        final maxH = MediaQuery.sizeOf(ctx).height * 0.25;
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
                      ImagePath.aroundYouAiVerifiedListingPreview,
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
    String orgName = '',
    String handle = '',
    String email = '',
  }) {
    final isDark = context.isDarkMode;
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
            'Verified badge',
            style: CustomTextStyle.body1B(
              color: isDark ? AppColors.neutral09 : AppColors.neutral01,
            ),
          ),
          // Scrollable: the body was already long enough to overflow a short
          // screen, and it grew again with the events section below.
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'To receive a verified badge, please email us your business credentials for review.\n'
                  'You will typically need to share your trade or business license number,\n'
                  'GST registration number, and shop establishment (or equivalent) registration details.\n'
                  'Our team will verify your documents and follow up if anything else is required.\n'
                  'Get verified to increase your visibility and credibility. Verified businesses are prominently displayed and marked in AI results, making it easier for users to find and trust you.\n',
                  style: CustomTextStyle.body3R(
                    color: isDark ? AppColors.neutral07 : AppColors.neutral04,
                  ),
                ),
                Text(
                  'Want to promote an event or exhibition?',
                  style: CustomTextStyle.body3SemiBold(
                    color: isDark ? AppColors.neutral09 : AppColors.neutral01,
                  ),
                ),
                4.toVerticalSizedBox,
                Text(
                  // "Events and Exhibitions" is spelled the way the
                  // organization type dropdown spells it, so the reader can
                  // match it by eye.
                  'Simply select Events and Exhibitions as your organization '
                  'type and submit your details for verification. Once '
                  'verified, you will get a verified page for your event or '
                  'exhibition, helping users discover and trust it on Around '
                  'You.',
                  style: CustomTextStyle.body3R(
                    color: isDark ? AppColors.neutral07 : AppColors.neutral04,
                  ),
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
                  orgName: orgName,
                  handle: handle,
                  email: email,
                );
              },
              child: Text(
                'Continue',
                style: CustomTextStyle.body3M(color: AppColors.primary01),
              ),
            ),
          ],
        );
      },
    );
  }
}

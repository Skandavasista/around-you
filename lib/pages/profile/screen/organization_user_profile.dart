import 'package:around_you/pages/profile/screen/profile.dart';
import 'package:flutter/material.dart';

/// Keep the existing organization-user route,
/// but use the shared profile UI.
class OrganizationUserProfile extends StatelessWidget {
  final String id;

  const OrganizationUserProfile({
    super.key,
    required this.id,
  });

  @override
  Widget build(BuildContext context) => MyProfile(
    profileParms: ProfileParms(
      userId: id,
      myProfile: false,
    ),
  );
}
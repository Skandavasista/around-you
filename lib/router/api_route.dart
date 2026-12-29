// ignore: non_constant_identifier_names
int PAGE_LIMIT = 10;

abstract class ApiRoute {
  static const getPlaces =
      'https://maps.googleapis.com/maps/api/place/autocomplete/json';
  static const getPlaceDetails =
      'https://maps.googleapis.com/maps/api/place/details/json';

  static const devURL = 'https://api.aroundyou.co.in';
  static const ngRok = 'https://p5tkk993-4005.inc1.devtunnels.ms';

  static const baseURL = devURL;
  // static const baseURL = ngRok;
  // static const mainURL = '$baseURL/ops-consumer/api/v1';
  // v2 routes verified against the supplied backend snapshot.
  static const v2Stage1 = '$baseURL/users/stage1';
  static const v2Stage2 = '$baseURL/users/stage2';
  static const v2TravelStage1 = '$baseURL/users/travel/stage1';
  static const v2TravelStage2 = '$baseURL/users/travel/stage2';
  static const v2Post = '$baseURL/users/postv2';
  static const v2ViewEvents = '$baseURL/users/engagement/events';
  static const v2MapOpens = '$baseURL/users/engagement/map-opens';
  static const v2SharePost = '$baseURL/users/share_post';
  static const v2WhatsNew = '$baseURL/users/whats_new';
  static const v2NeedHelp = '$baseURL/users/need_help';
  static const v2Memory = '$baseURL/users/drop_a_memory_v2_posts';
  static const v2OrganizationPost = '$baseURL/orgs/postsv2';
  static const v2Reach = '$baseURL/users/reach';
  static const v2RankChip = '$baseURL/users/rank_chip';
  static const v2LocalReach = '$baseURL/users/local_reach';
  static const v2TravelLocalReach = '$baseURL/users/travel/local_reach';
  static const v2ProfileHeader = '$baseURL/users/profile_header';
  static const v2MyProfileHeader = '$baseURL/users/my_profile_header';
  static const v2ProfileStats = '$baseURL/users/profile_stats';
  static const v2Following = '$baseURL/users/following_users';
  static const v2FollowUser = '$baseURL/users/follow';
  static const v2FollowOrg = '$baseURL/users/follow_organization';
  static const v2LiveNotify = '$baseURL/users/live_notify';
  static const v2UserComments = '$baseURL/users/commentsv2';
  static const v2UserReplies = '$baseURL/users/comment_repliesv2';
  static const v2UserOrgComments = '$baseURL/users/org_commentsv2';
  static const v2UserOrgReplies = '$baseURL/users/org_comment_repliesv2';
  static const v2OrgComments = '$baseURL/orgs/commentsv2';
  static const v2OrgReplies = '$baseURL/orgs/comment_repliesv2';

  static const suggestUserName = '$baseURL/users/suggest';
  static const checkUserName = '$baseURL/users/check';
  static const assignUserRole = '$baseURL/users/assign-role';
  static const createUserProfile = '$baseURL/users/';
  static const checkUserPost = '$baseURL/users/check_posts';
  static const generatedPreassignedUrl =
      '$baseURL/users/generate-presigned-url';
  static const userRegularPost = '$baseURL/users/regular_posts';
  static const userPost = '$baseURL/users/posts';
  static const postUserComment = '$baseURL/users/comments';
  static const postUserOrgsComment = '$baseURL/users/org_comments';
  static const postBloggerComment = '$baseURL/users/blog_comments';
  static const upVotedUserPost = '$baseURL/users/votes';
  static const userEmergency = '$baseURL/users/emergency_posts';
  static const lostAndFound = '$baseURL/users/lost_posts';
  static const rentalPost = '$baseURL/users/rental_posts';
  static const dropMemoryPost = '$baseURL/users/drop_a_memory_posts';
  static const localEventPost = '$baseURL/users/local_events_posts';

  static const orgGeneratedPreassignedUrl =
      '$baseURL/orgs/generate-presigned-url';
  static const checkOrgPost = '$baseURL/orgs/check_posts';
  static const assignOrganizationRole = '$baseURL/orgs/assign-role';
  static const createOrganizationProfile = '$baseURL/orgs/';

  /// GET → `{ "is_verified": bool }`
  static const orgsGetVerifiedStatus = '$baseURL/orgs/get_verified_status';

  /// GET → `{ "is_verified": bool }`
  static const blogsGetVerifiedStatus = '$baseURL/blogs/get_verified_status';
  static const suggestOrgName = '$baseURL/orgs/suggest';
  static const checkOrgName = '$baseURL/orgs/check';
  static const checkUrl = '$baseURL/orgs/check_url';
  static const createOrganizationPost = '$baseURL/orgs/posts';
  static const orgsPost = '$baseURL/orgs/posts';
  static const orgsGetTotalPosts = '$baseURL/orgs/get_total_posts';
  static const postOrgsComment = '$baseURL/orgs/comments';
  static const upVotedOrgsPost = '$baseURL/orgs/votes';
  static const upVotedUserOrgsPost = '$baseURL/users/org_votes';
  static const assignBlogsRole = '$baseURL/blogs/assign-role';
  static const createloggerProfile = '$baseURL/blogs/';
  static const suggestBlogsName = '$baseURL/blogs/suggest';
  static const checkBlogsName = '$baseURL/blogs/check';
  static const blogGeneratedPreassignedUrl =
      '$baseURL/blogs/generate-presigned-url';
  static const checkBlogsPost = '$baseURL/blogs/check_posts';
  static const createBlogPost = '$baseURL/blogs/posts';
  static const blogsPost = '$baseURL/blogs/posts';
  static const blogsGetTotalPosts = '$baseURL/blogs/get_total_posts';
  static const postBlogsComment = '$baseURL/blogs/comments';
  static const upVotedBlogsPost = '$baseURL/blogs/votes';
  static const upVotedUserBlogsPost = '$baseURL/users/blog_votes';
  static const userProfile = '$baseURL/users/profile';
  static const userProfileById = '$baseURL/users/get_user_profile';
  static const bloggerProfile = '$baseURL/users/blog_profile';
  static const bloggerUserProfile = '$baseURL/blogs/get_user_profile';
  static const organizationUserProfile = '$baseURL/orgs/get_user_profile';
  static const userOrganizationProfile = '$baseURL/users/org_profile';
  static const getUserOrganizationPost = '$baseURL/users/org_posts';
  static const getUserBlogPost = '$baseURL/users/blog_posts';
  static const travelModeBlogger = '$baseURL/users/travel/blog_posts';
  static const travelModeOrganization = '$baseURL/users/travel/org_posts';
  static const travelModeUser = '$baseURL/users/travel/posts';
  static const mostBlogger = '$baseURL/users/most_blogged';
  static const mostTravelBlogger = '$baseURL/users/travel/most_blogged';
  static const exploreNormal = '$baseURL/users/search_name';
  static const exploreTraveModeNormal = '$baseURL/users/travel/search_name';
  static const organizationProfile = '$baseURL/orgs/';
  static const bloggersProfile = '$baseURL/blogs/';
  static const followUser = '$baseURL/users/follow_blogger';
  static const blockUser = '$baseURL/users/block_user';
  static const blockBlogUser = '$baseURL/blogs/block_user';
  static const blockOrgsUser = '$baseURL/orgs/block_user';
  static const saveUserPost = '$baseURL/users/save_posts';
  static const unSaveUserPost = '$baseURL/users/unsave_posts';
  static const blockedUser = '$baseURL/users/blocked_users';
  static const blockedBlogUser = '$baseURL/blogs/blocked_entity';
  static const blockedOrgsUser = '$baseURL/orgs/blocked_entity';
  static const unblockedUser = '$baseURL/users/unblock_user';
  static const unblockedBlogUser = '$baseURL/blogs/unblock_user';
  static const unblockedOrgsUser = '$baseURL/orgs/unblock_user';

  // Chat guard: is chat with these peers permitted? Denies when either side
  // blocked the other (block is bidirectional for chat) or the other account
  // was deleted. Same contract on all three; the app posts to the one matching
  // its own account role, and the caller identity comes from the token.
  static const checkChatAllowedUser = '$baseURL/users/check_chat_allowed';
  static const checkChatAllowedBlogs = '$baseURL/blogs/check_chat_allowed';
  static const checkChatAllowedOrgs = '$baseURL/orgs/check_chat_allowed';
  static const savedPost = '$baseURL/users/get_saved_posts';
  static const likedPost = '$baseURL/users/my_activity/votes';
  static const commentedOnPosts = '$baseURL/users/my_activity/comments';
  static const getUserLeaderShipBoard = '$baseURL/users/public_leader_board';
  static const getUserTravelLeaderShipBoard =
      '$baseURL/users/travel/public_leader_board';
  static const getEditUserProfile = '$baseURL/users/edit_profile';
  static const getEditBloggerProfile = '$baseURL/blogs/edit_profile';
  static const getEditOrganizationProfile = '$baseURL/orgs/edit_profile';
  static const updateUser = '$baseURL/users/';
  static const deleteBlogger = '$baseURL/blogs/delete';
  static const deleteOrgs = '$baseURL/orgs/delete';
  static const getBloggerFollowedUser = '$baseURL/blogs/user_followed';
  static const getBloggerFollowersCount =
      '$baseURL/blogs/get_number_of_followers';
  static const updateBlogger = '$baseURL/blogs/';
  static const updateOrganization = '$baseURL/orgs/update';
  static const updateLocation = '$baseURL/users/eligible_to_update_location';
  static const termAndCondition =
      '$baseURL/users/my_activity/terms_and_conditions';
  static const privacyPolicy = '$baseURL/users/my_activity/privacy_policy';
  static const followedBlogger = '$baseURL/users/followed_bloggers';
  static const reportUser = '$baseURL/report/';
  static const deletePost = '$baseURL/users/posts';
  static const deleteBlogsPost = '$baseURL/blogs/posts';
  static const deleteOrgsPost = '$baseURL/orgs/posts';
  // Deleting a comment is scoped BOTH ways: by the account doing it and, for a
  // user, by the kind of post the comment sits on. A user's comment on a
  // blogger post lives with /users/blog_comments, so deleting it through
  // /users/comment answers 404 "Comment not found".
  static const deleteComment = '$baseURL/users/comment';
  static const deleteUserBlogComment = '$baseURL/users/blog_comments';
  static const deleteUserOrgsComment = '$baseURL/users/org_comments';
  static const deleteBlogComment = '$baseURL/blogs/comment';
  static const deleteOrgsComment = '$baseURL/orgs/comment';
  static const postByUserId = '$baseURL/users/post';
  static const postByBlogId = '$baseURL/blogs/post';
  static const postByOrgsId = '$baseURL/orgs/post';
  static const getTravelNotification = '$baseURL/users/travel/notification';

  static String getGooglePlacesUrl(String apiKey) =>
      'https://maps.googleapis.com/maps/api/place/autocomplete/json?key=$apiKey';
  static String getGooglePlaceDetailsUrl(String apiKey) =>
      'https://maps.googleapis.com/maps/api/place/details/json?key=$apiKey';

  static String getGoogleMapsNavigationUrl(String lat, String lng) =>
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';

  bool get isDevEnv {
    if (ApiRoute.baseURL.contains(ApiRoute.devURL)) {
      return false;
    }
    return true;
  }
}

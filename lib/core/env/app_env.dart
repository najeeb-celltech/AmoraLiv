/// Compile-time environment configuration.
/// Override with --dart-define-from-file=dart_defines.json or individual --dart-define flags.
class AppEnv {
  /// Private 1:1 voice/video calling is off. Live rooms, gifts, chat, and coins stay on.
  /// Re-enable with `--dart-define=ENABLE_PRIVATE_CALLS=true`.
  static const enablePrivateCalls = bool.fromEnvironment(
    'ENABLE_PRIVATE_CALLS',
    defaultValue: false,
  );

  static const appwriteEndpoint = String.fromEnvironment(
    'APPWRITE_ENDPOINT',
    defaultValue: 'https://fra.cloud.appwrite.io/v1',
  );
  static const appwriteProjectId = String.fromEnvironment(
    'APPWRITE_PROJECT_ID',
    defaultValue: 'YOUR_APPWRITE_PROJECT_ID',
  );
  static const databaseId = String.fromEnvironment(
    'APPWRITE_DATABASE_ID',
    defaultValue: 'amora-db',
  );

  static const zegoAppId = int.fromEnvironment(
    'ZEGO_APP_ID',
    defaultValue: 1385153762,
  );
  static const zegoAppSign = String.fromEnvironment(
    'ZEGO_APP_SIGN',
    defaultValue: '370a28d350da58bdefa971fae3d9e347bdf4eff2bca9693f591fcb1922d92e6b',
  );

  static const razorpayKeyId = String.fromEnvironment(
    'RAZORPAY_KEY_ID',
    defaultValue: 'YOUR_RAZORPAY_KEY_ID',
  );

  static const usersCollection = 'users';
  static const walletsCollection = 'wallets';
  static const coinPackagesCollection = 'coin_packages';
  static const pricingConfigCollection = 'pricing_config';
  static const purchasesCollection = 'purchases';
  static const walletTransactionsCollection = 'wallet_transactions';
  static const callsCollection = 'calls';
  static const chatThreadsCollection = 'chat_threads';
  static const chatMessagesCollection = 'chat_messages';
  static const postsCollection = 'posts';
  static const postCommentsCollection = 'post_comments';
  static const likesCollection = 'likes';
  static const storyViewsCollection = 'story_views';
  static const followsCollection = 'follows';
  static const reportsCollection = 'reports';
  static const payoutRequestsCollection = 'payout_requests';
  static const notificationsCollection = 'notifications';
  static const liveRoomsCollection = 'live_rooms';
  static const liveCommentsCollection = 'live_comments';
  static const giftCatalogCollection = 'gift_catalog';
  static const liveGiftsCollection = 'live_gifts';

  static const avatarsBucket = 'avatars';
  static const postImagesBucket = 'avatars';
  static const chatMediaBucket = 'avatars';
  static const reportAttachmentsBucket = 'report_attachments';
  static const kycBucket = 'kyc_documents';
  static const badgeIconsBucket = 'badge_icons';

  static const kycCollection = 'kyc_submissions';

  static const fnZegoToken = 'zego-token';
  static const fnCallSession = 'call-session';
  static const fnNearbyUsers = 'nearby-users';
  static const fnRazorpayCreateOrder = 'razorpay-create-order';
  static const fnPayoutRequest = 'payout-request';
  static const fnPayoutProcess = 'payout-process';
  static const fnSocialFeed = 'social-feed';
  static const fnSocialEngage = 'social-engage';
  static const fnLiveSession = 'live-session';
  static const fnReportAndBan = 'report-and-ban';
  static const fnFcmSend = 'fcm-send';
  static const fnPasswordReset = 'password-reset';
  static const fnEmailOtp = 'email-otp';
  static const fnPhoneOtp = 'phone-otp';
  static const fnKycSubmit = 'kyc-submit';
  static const fnCommerce = 'commerce';
  static const fnLeaderboard = 'leaderboard';
}

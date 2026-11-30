import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/screens/LoginScreen.dart';
import 'package:ai_girlfriend/screens/RegisterScreen.dart';
import 'package:ai_girlfriend/screens/EmailVerificationScreen.dart';
import 'package:ai_girlfriend/widgets/AdRewardDialog.dart';
import 'package:ai_girlfriend/widgets/ReferralShareDialog.dart';
import 'package:ai_girlfriend/entity/PlayStoreConfig.dart';
import 'package:ai_girlfriend/api/PlayStoreApi.dart';
import 'package:ai_girlfriend/widgets/payment/recharge_screen.dart';
import 'package:ai_girlfriend/services/AdMobService.dart';
import 'package:ai_girlfriend/services/AppUpdateService.dart';
import 'package:ai_girlfriend/screens/ForceUpdateScreen.dart';
import 'package:ai_girlfriend/services/ShorebirdService.dart';
import 'package:ai_girlfriend/widgets/ReportContentDialog.dart';
import 'package:ai_girlfriend/widgets/ReportBugDialog.dart';
import 'package:ai_girlfriend/widgets/CallBottomSheet.dart';
import 'package:ai_girlfriend/widgets/ComingSoonModal.dart';
import 'package:ai_girlfriend/api/ChatApi.dart';
import 'package:ai_girlfriend/services/CreditService.dart';
import 'package:ai_girlfriend/screens/ProfileScreen.dart';
import 'package:ai_girlfriend/screens/forgot_password_screen.dart';

void main() {
  group('User Model Tests', () {
    test('User.fromJson parses email and isEmailVerified correctly', () {
      final json = {
        '_id': '12345',
        'email': 'user@example.com',
        'isEmailVerified': true,
        'username': 'Rahul',
        'password': 'hashedpassword',
        'creditBalance': 10.5,
        'createdAt': '2025-01-01T00:00:00.000Z',
        'updatedAt': '2025-01-02T00:00:00.000Z',
        '__v': 0,
        'paymentProcessing': false,
      };

      final user = User.fromJson(json);
      expect(user.id, '12345');
      expect(user.email, 'user@example.com');
      expect(user.isEmailVerified, isTrue);
      expect(user.username, 'Rahul');
      expect(user.creditBalance, 10.5);

      final outputJson = user.toJson();
      expect(outputJson['email'], 'user@example.com');
      expect(outputJson['isEmailVerified'], isTrue);
      expect(outputJson['username'], 'Rahul');
    });

    test('User.fromJson handles legacy user without email', () {
      final json = {
        '_id': '12345',
        'username': 'LegacyUser',
        'password': 'hashedpassword',
        'creditBalance': 1.0,
        'createdAt': '2025-01-01T00:00:00.000Z',
        'updatedAt': '2025-01-02T00:00:00.000Z',
        '__v': 0,
        'paymentProcessing': false,
      };

      final user = User.fromJson(json);
      expect(user.email, isNull);
      expect(user.isEmailVerified, isFalse);
      expect(user.username, 'LegacyUser');

      final outputJson = user.toJson();
      expect(outputJson.containsKey('email'), isFalse);
    });

    test('User.fromJson parses gender correctly', () {
      final json = {
        '_id': '12345',
        'email': 'user@example.com',
        'isEmailVerified': true,
        'username': 'Rahul',
        'gender': 'male',
        'password': 'hashedpassword',
        'creditBalance': 10.5,
        'createdAt': '2025-01-01T00:00:00.000Z',
        'updatedAt': '2025-01-02T00:00:00.000Z',
        '__v': 0,
        'paymentProcessing': false,
      };

      final user = User.fromJson(json);
      expect(user.gender, 'male');

      final outputJson = user.toJson();
      expect(outputJson['gender'], 'male');
    });

    test('User.fromJson parses credit expiry fields correctly', () {
      final json = {
        '_id': '12345',
        'username': 'Rahul',
        'password': 'hashedpassword',
        'creditBalance': 50.0,
        'createdAt': '2025-01-01T00:00:00.000Z',
        'updatedAt': '2025-01-02T00:00:00.000Z',
        '__v': 0,
        'paymentProcessing': false,
        'expiryDaysRemaining': 30,
        'expiringCredits': 50.0,
        'nextCreditExpiryDate': '2025-01-31T00:00:00.000Z',
      };

      final user = User.fromJson(json);
      expect(user.expiryDaysRemaining, 30);
      expect(user.expiringCredits, 50.0);
      expect(user.nextCreditExpiryDate, isNotNull);

      final outputJson = user.toJson();
      expect(outputJson['expiryDaysRemaining'], 30);
      expect(outputJson['expiringCredits'], 50.0);
    });
  });

  group('LoginScreen Widget Tests', () {
    testWidgets('renders Username or Email field, Password, and buttons', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      expect(find.text("Welcome Back!"), findsOneWidget);
      expect(find.text("Username or Email"), findsOneWidget);
      expect(find.text("Enter your username or email"), findsOneWidget);
      expect(find.text("Password"), findsOneWidget);
      expect(find.text("Enter your password"), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, "Login"), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, "Register"), findsOneWidget);
    });

    testWidgets('validates empty identifier and password inputs', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      final loginBtn = find.widgetWithText(ElevatedButton, "Login");
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();

      expect(find.text("Username or email required"), findsOneWidget);
      expect(find.text("Password required"), findsOneWidget);
    });
  });

  group('RegisterScreen Widget Tests', () {
    testWidgets('renders Username, Email, Password, Confirm Password fields', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

      expect(find.text("Register ✨"), findsOneWidget);
      expect(find.text("Username"), findsOneWidget);
      expect(find.text("Email"), findsOneWidget);
      expect(find.text("I am"), findsOneWidget);
      expect(find.text("Male"), findsOneWidget);
      expect(find.text("Female"), findsOneWidget);
      expect(find.text("He / Him"), findsOneWidget);
      expect(find.text("She / Her"), findsOneWidget);
      expect(find.text("Password"), findsOneWidget);
      expect(find.text("Confirm Password"), findsOneWidget);
      expect(find.textContaining("Referral Code"), findsOneWidget);
      expect(
        find.widgetWithText(ElevatedButton, "Register 💫"),
        findsOneWidget,
      );
    });

    testWidgets(
      'validates all required fields, email format, gender and matching passwords',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

        final registerBtn = find.widgetWithText(ElevatedButton, "Register 💫");
        await tester.ensureVisible(registerBtn);

        // Tap Register with empty inputs
        await tester.tap(registerBtn);
        await tester.pump();

        expect(find.text("Username required"), findsOneWidget);
        expect(find.text("Email required"), findsOneWidget);
        expect(find.text("Password required"), findsOneWidget);
        expect(find.text("Please select your gender"), findsOneWidget);

        // Enter username, invalid email, mismatched passwords
        final textFields = find.byType(TextFormField);
        await tester.enterText(textFields.at(0), "Rahul");
        await tester.enterText(textFields.at(1), "invalid-email");
        await tester.enterText(textFields.at(2), "password123");
        await tester.enterText(textFields.at(3), "differentpassword");

        await tester.tap(registerBtn);
        await tester.pump();

        expect(find.text("Please enter a valid email address"), findsOneWidget);
        expect(find.text("Passwords do not match"), findsOneWidget);
      },
    );

    testWidgets('allows selecting male and female genders', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

      final maleCard = find.byKey(const Key("gender_card_male"));
      final femaleCard = find.byKey(const Key("gender_card_female"));

      expect(maleCard, findsOneWidget);
      expect(femaleCard, findsOneWidget);

      await tester.tap(maleCard);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      await tester.tap(femaleCard);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });
  });

  group('EmailVerificationScreen Widget Tests', () {
    testWidgets('renders email verification UI elements correctly', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: EmailVerificationScreen(
            email: "test@example.com",
            username: "Rahul",
          ),
        ),
      );

      expect(find.text("Verify Your Email ✉️"), findsOneWidget);
      expect(find.text("test@example.com"), findsOneWidget);
      expect(find.text("⏱️ Code expires in 10 minutes"), findsOneWidget);
      expect(find.text("Verification Code"), findsOneWidget);
      expect(
        find.widgetWithText(ElevatedButton, "Verify & Activate 💕"),
        findsOneWidget,
      );
      expect(find.textContaining("Resend code in"), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, "Back to Login 🔙"),
        findsOneWidget,
      );
    });

    testWidgets('validates 6-digit OTP requirement', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: EmailVerificationScreen(email: "test@example.com"),
        ),
      );

      final verifyBtn = find.widgetWithText(
        ElevatedButton,
        "Verify & Activate 💕",
      );
      await tester.ensureVisible(verifyBtn);

      // Tap without code
      await tester.tap(verifyBtn);
      await tester.pump();
      expect(find.text("Verification code required"), findsOneWidget);

      // Enter short code
      await tester.enterText(find.byType(TextFormField), "123");
      await tester.tap(verifyBtn);
      await tester.pump();
      expect(find.text("Enter the complete 6-digit code"), findsOneWidget);
    });
  });

  group('AdRewardDialog & Google AdMob Tests', () {
    test('AdMobService holds correct App ID and Rewarded Ad Unit IDs', () {
      expect(AdMobService.appId, 'ca-app-pub-3047817166053977~2286044029');
      expect(
        AdMobService.productionRewardedAdUnitId,
        'ca-app-pub-3047817166053977/6898262366',
      );
      expect(
        AdMobService.sampleRewardedAdUnitIdAndroid,
        'ca-app-pub-3940256099942544/5224354917',
      );

      AdMobService.useSampleAds = true;
      expect(
        AdMobService.rewardedAdUnitId,
        'ca-app-pub-3940256099942544/5224354917',
      );

      AdMobService.useSampleAds = false;
      expect(
        AdMobService.rewardedAdUnitId,
        'ca-app-pub-3047817166053977/6898262366',
      );
    });

    testWidgets(
      'renders AdRewardDialog with sponsor, reward badge, and Google Ad action without auto-timer',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: AdRewardDialog())),
        );

        // Verify header and reward indicator
        expect(find.text("A little something for you"), findsOneWidget);
        expect(find.text("+0.5 credits"), findsOneWidget);
        expect(
          find.widgetWithText(ElevatedButton, "Watch video"),
          findsOneWidget,
        );
        expect(find.byType(Switch), findsOneWidget);
      },
    );
  });

  group('Referral & Network Loop Tests', () {
    test('User.fromJson parses referral fields correctly', () {
      final json = {
        '_id': '12345',
        'username': 'Rahul',
        'password': 'hashedpassword',
        'creditBalance': 15.0,
        'createdAt': '2025-01-01T00:00:00.000Z',
        'updatedAt': '2025-01-02T00:00:00.000Z',
        '__v': 0,
        'paymentProcessing': false,
        'referralCode': 'REF99AA',
        'referralCount': 3,
        'totalReferralCreditsEarned': 15.0,
      };

      final user = User.fromJson(json);
      expect(user.referralCode, 'REF99AA');
      expect(user.referralCount, 3);
      expect(user.totalReferralCreditsEarned, 15.0);
    });

    test(
      'ReferralInfo.fromJson parses dashboard and friend list correctly',
      () {
        final json = {
          'referralCode': 'REF88BB',
          'referralLink': 'https://arikil.ai/invite?ref=REF88BB',
          'creditBalance': 20.0,
          'referralCount': 2,
          'totalReferralCreditsEarned': 10.0,
          'rewardPerReferral': 5.0,
          'inviteeBonus': 5.0,
          'dailyShareBonus': 1.0,
          'canClaimDailyShare': true,
          'nextShareClaimAt': null,
          'recentReferrals': [
            {
              'username': 'Maya',
              'isVerified': true,
              'joinedAt': '2025-01-01T00:00:00.000Z',
              'creditsEarned': 5.0,
            },
            {
              'username': 'Arjun',
              'isVerified': false,
              'joinedAt': '2025-01-02T00:00:00.000Z',
              'creditsEarned': 0.0,
            },
          ],
        };

        final info = ReferralInfo.fromJson(json);
        expect(info.referralCode, 'REF88BB');
        expect(info.referralLink, 'https://arikil.ai/invite?ref=REF88BB');
        expect(info.referralCount, 2);
        expect(info.totalReferralCreditsEarned, 10.0);
        expect(info.rewardPerReferral, 5.0);
        expect(info.canClaimDailyShare, isTrue);
        expect(info.recentReferrals.length, 2);
        expect(info.recentReferrals[0].username, 'Maya');
        expect(info.recentReferrals[0].isVerified, isTrue);
        expect(info.recentReferrals[0].creditsEarned, 5.0);
      },
    );

    testWidgets(
      'renders ReferralShareDialog header and loading/modal elements',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: ReferralShareDialog())),
        );

        // Verify header and subtitle
        expect(find.text("Invite & Earn Credits"), findsOneWidget);
        expect(
          find.text("Invite a friend. Earn credits together."),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.card_giftcard_outlined), findsOneWidget);
      },
    );
  });

  group('Play Store Payments Tests', () {
    test(
      'PlayStoreConfig maps plans to valid Google Play in-app product IDs',
      () {
        expect(PlayStoreConfig.getProductId("50"), "credits_50");
        expect(PlayStoreConfig.getProductId("100"), "credits_100");
        expect(PlayStoreConfig.getProductId("200"), "credits_200");
        expect(PlayStoreConfig.getProductId("39"), "credits_50");
        expect(PlayStoreConfig.getProductId("99"), "credits_100");
        expect(PlayStoreConfig.getProductId("199"), "credits_200");
        expect(PlayStoreConfig.hasProductId("50"), isTrue);
        expect(PlayStoreConfig.hasProductId("100"), isTrue);
        expect(PlayStoreConfig.hasProductId("200"), isTrue);
        expect(PlayStoreConfig.hasProductId("9999"), isFalse);

        expect(PlayStoreConfig.productCredits["credits_50"], 50);
        expect(PlayStoreConfig.productCredits["credits_100"], 100);
        expect(PlayStoreConfig.productCredits["credits_200"], 200);
      },
    );

    test('PlayStoreVerifyResponse parses backend verification response', () {
      final json = {
        'success': true,
        'message': 'Successfully purchased 50 Credits Pack! +50 credits added.',
        'creditBalance': 60.0,
        'creditsAdded': 50.0,
        'paymentId': 'pay_12345',
        'orderId': 'GPA.1234-5678-9012',
      };

      final response = PlayStoreVerifyResponse.fromJson(json);
      expect(response.isSuccess, isTrue);
      expect(response.creditBalance, 60.0);
      expect(response.creditsAdded, 50.0);
      expect(response.paymentId, 'pay_12345');
      expect(response.orderId, 'GPA.1234-5678-9012');
    });

    testWidgets(
      'renders RechargeScreen with credit packs and Play Store Buy buttons',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            home: RechargeScreen(username: "Rahul", onRecharge: (_) {}),
          ),
        );

        // Verify header and packs
        expect(find.text("Recharge Credits"), findsOneWidget);
        expect(find.text("50 Credits"), findsOneWidget);
        expect(find.text("100 Credits"), findsOneWidget);
        expect(find.text("200 Credits"), findsOneWidget);
        expect(find.text("Watch Ads for Credits"), findsOneWidget);
        expect(find.text("Invite Friends"), findsOneWidget);
        expect(find.widgetWithText(ElevatedButton, "Buy"), findsNWidgets(3));
      },
    );
  });

  group('In-App Force Update Tests', () {
    test('AppUpdateService holds correct package and Play Store URLs', () {
      expect(AppUpdateService.packageName, "com.ciltriq.arikil");
      expect(
        AppUpdateService.playStoreMarketUrl,
        "market://details?id=com.ciltriq.arikil",
      );
      expect(
        AppUpdateService.playStoreWebUrl,
        "https://play.google.com/store/apps/details?id=com.ciltriq.arikil",
      );

      AppUpdateService.forceUpdateForTesting = false;
      expect(AppUpdateService.instance.isUpdateRequired, false);

      AppUpdateService.forceUpdateForTesting = true;
      expect(AppUpdateService.instance.isUpdateRequired, true);

      AppUpdateService.forceUpdateForTesting = false;
    });

    testWidgets(
      'renders ForceUpdateScreen with mandatory update badge and buttons',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(const MaterialApp(home: ForceUpdateScreen()));

        // Verify UI elements
        expect(find.text("MANDATORY UPDATE"), findsOneWidget);
        expect(find.text("Update Required"), findsOneWidget);
        expect(
          find.textContaining("A new version of Arikil is available"),
          findsOneWidget,
        );
        expect(find.text("Update Now"), findsOneWidget);
        expect(find.text("Open in Google Play Store"), findsOneWidget);

        // Verify non-dismissible PopScope
        final popScopeFinder = find.byWidgetPredicate(
          (widget) => widget is PopScope,
        );
        expect(popScopeFinder, findsOneWidget);
        final popScope = tester.widget<PopScope>(popScopeFinder);
        expect(popScope.canPop, false);
      },
    );
  });

  group('Shorebird Code Push Tests', () {
    test(
      'ShorebirdService initializes and handles non-shorebird environments safely',
      () async {
        expect(ShorebirdService.instance.isAvailable, false);

        final patchNumber = await ShorebirdService.instance
            .getCurrentPatchNumber();
        expect(patchNumber, isNull);

        final downloaded = await ShorebirdService.instance
            .checkForAndDownloadPatch();
        expect(downloaded, false);
      },
    );
  });

  group('Report & AI Content Policy Tests', () {
    test('ChatMessage.fromJson parses reaction and isReported correctly', () {
      final json = {
        '_id': 'msg_123',
        'userId': 'user_456',
        'from': 'ai',
        'text': 'Hello dear!',
        'characterId': 'char_789',
        'createdAt': '2026-01-01T10:00:00.000Z',
        'reaction': 'like',
        'isReported': true,
      };

      final msg = ChatMessage.fromJson(json);
      expect(msg.id, 'msg_123');
      expect(msg.text, 'Hello dear!');
      expect(msg.reaction, 'like');
      expect(msg.isReported, true);
    });

    testWidgets('ReportContentDialog renders policy elements and reasons', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ReportContentDialog(
              characterName: 'Keerthi',
              messageText: 'Sample offensive AI response',
            ),
          ),
        ),
      );

      expect(find.text('Report Offensive Content'), findsOneWidget);
      expect(find.text('In-App AI Content Moderation'), findsOneWidget);
      expect(find.text('Flagged Message'), findsOneWidget);
      expect(find.text('Sample offensive AI response'), findsOneWidget);
      expect(find.text('Sexually explicit or inappropriate'), findsOneWidget);
      expect(find.text('Hate speech, harassment, or bullying'), findsOneWidget);
      expect(find.text('Submit Report'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('ReportBugDialog renders category options and inputs', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ReportBugDialog(initialEmail: 'test@example.com'),
          ),
        ),
      );

      expect(find.text('Report a Bug'), findsOneWidget);
      expect(find.text('Help us resolve issues quickly'), findsOneWidget);
      expect(find.text('Issue Category'), findsOneWidget);
      expect(find.text('Chat / AI Response Issue'), findsOneWidget);
      expect(find.text('Describe the Bug *'), findsOneWidget);
      expect(find.text('Contact Email (Optional)'), findsOneWidget);
      expect(find.text('test@example.com'), findsOneWidget);
      expect(find.text('Submit Bug'), findsOneWidget);
    });

    test(
      'TtsResult stores success, audio bytes, and 4 credit deduction correctly',
      () {
        final ttsSuccess = TtsResult(
          success: true,
          audioBytes: Uint8List.fromList([1, 2, 3, 4]),
          remainingCredits: 6.0,
        );
        expect(ttsSuccess.success, isTrue);
        expect(ttsSuccess.audioBytes?.length, 4);
        expect(ttsSuccess.remainingCredits, 6.0);
        expect(ttsSuccess.isInsufficientCredits, isFalse);

        final ttsInsufficient = TtsResult(
          success: false,
          isInsufficientCredits: true,
          errorMessage:
              'Insufficient credits to play voice message. You need 4 credits.',
        );
        expect(ttsInsufficient.success, isFalse);
        expect(ttsInsufficient.isInsufficientCredits, isTrue);
        expect(ttsInsufficient.errorMessage, contains('4 credits'));
      },
    );

    test('CallResult parses Bolna call response and credit status', () {
      final successCall = CallResult(
        success: true,
        message: 'Calling +919876543210... You will receive a call shortly!',
        callId: 'call_123',
        executionId: 'exec_456',
        creditBalance: 18.0,
      );
      expect(successCall.success, isTrue);
      expect(successCall.callId, 'call_123');
      expect(successCall.executionId, 'exec_456');
      expect(successCall.creditBalance, 18.0);
      expect(successCall.isInadequateCredits, isFalse);

      final inadequateCall = CallResult(
        success: false,
        isInadequateCredits: true,
        errorMessage: 'Minimum 10 credits required to initiate call.',
      );
      expect(inadequateCall.success, isFalse);
      expect(inadequateCall.isInadequateCredits, isTrue);
      expect(inadequateCall.errorMessage, contains('10 credits'));
    });

    testWidgets('CallBottomSheet renders character name, 10 credits badge and inputs', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CallBottomSheet(
              characterName: 'Maya',
              characterPhoto: 'https://example.com/maya.png',
              characterId: 'char_123',
            ),
          ),
        ),
      );

      expect(find.text('Call with Maya'), findsOneWidget);
      expect(
        find.text('Minimum 10 credits required to initiate call'),
        findsOneWidget,
      );
      expect(find.text('+91'), findsOneWidget);
      expect(find.text('Enter phone number'), findsOneWidget);
      expect(find.text('Call Maya'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('ComingSoonModal supports custom title, description and icon', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ComingSoonModal(
              title: 'Coming Soon!',
              description:
                  'Voice call feature with Maya\nwill be available soon.',
              icon: Icons.phone_in_talk_rounded,
            ),
          ),
        ),
      );

      expect(find.text('Coming Soon!'), findsOneWidget);
      expect(
        find.text('Voice call feature with Maya\nwill be available soon.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.phone_in_talk_rounded), findsOneWidget);
      expect(find.text('Got it!'), findsOneWidget);
    });

    testWidgets('ComingSoonModal.show displays bottom sheet and pops on button tap', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => ComingSoonModal.show(
                  context,
                  title: 'New Feature!',
                  description: 'This is coming soon.',
                  icon: Icons.star_rounded,
                ),
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('New Feature!'), findsOneWidget);
      expect(find.text('This is coming soon.'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);

      await tester.tap(find.text('Got it!'));
      await tester.pumpAndSettle();

      expect(find.text('New Feature!'), findsNothing);
    });

    test('CreditService updates balance, notifies listeners, and handles payment lifecycle', () {
      final service = CreditService.instance;
      double? notifiedBalance;
      bool? notifiedProcessing;

      service.creditsNotifier.addListener(() {
        notifiedBalance = service.creditsNotifier.value;
      });
      service.paymentProcessingNotifier.addListener(() {
        notifiedProcessing = service.paymentProcessingNotifier.value;
      });

      service.updateCredits(100.0);
      expect(service.creditsNotifier.value, 100.0);
      expect(notifiedBalance, 100.0);

      service.notifyPaymentInitiated();
      expect(service.paymentProcessingNotifier.value, isTrue);
      expect(notifiedProcessing, isTrue);

      service.updatePaymentProcessing(false);
      expect(service.paymentProcessingNotifier.value, isFalse);
      expect(notifiedProcessing, isFalse);

      // Expiry info & batches
      service.updateExpiryInfo(5, 20.0, [
        const CreditBatchExpiry(amount: 20.0, daysRemaining: 5),
        const CreditBatchExpiry(amount: 50.0, daysRemaining: 25),
      ]);
      expect(service.expiryDaysNotifier.value, 5);
      expect(service.expiringCreditsNotifier.value, 20.0);
      expect(service.expiringBatchesNotifier.value.length, 2);
      expect(service.expiringBatchesNotifier.value[0].amount, 20.0);
      expect(service.expiringBatchesNotifier.value[1].daysRemaining, 25);
    });

    test('User.fromJson parses expiringBatches correctly', () {
      final json = {
        '_id': 'user_batch_123',
        'username': 'BatchUser',
        'password': 'hashedpassword',
        'creditBalance': 70.0,
        'createdAt': '2025-01-01T00:00:00.000Z',
        'updatedAt': '2025-01-02T00:00:00.000Z',
        '__v': 0,
        'paymentProcessing': false,
        'expiryDaysRemaining': 5,
        'expiringCredits': 70.0,
        'expiringBatches': [
          {'amount': 20.0, 'expiryDaysRemaining': 5},
          {'amount': 50.0, 'expiryDaysRemaining': 20},
        ],
      };

      final user = User.fromJson(json);
      expect(user.expiringBatches.length, 2);
      expect(user.expiringBatches[0].amount, 20.0);
      expect(user.expiringBatches[0].daysRemaining, 5);
      expect(user.expiringBatches[1].amount, 50.0);
      expect(user.expiringBatches[1].daysRemaining, 20);

      final output = user.toJson();
      expect(output['expiringBatches'], isNotNull);
      expect((output['expiringBatches'] as List).length, 2);
    });

    testWidgets('ProfileScreen renders single credit expiry nudge', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      CreditService.instance.updateCredits(50.0);
      CreditService.instance.updateExpiryInfo(15, 50.0, [
        const CreditBatchExpiry(amount: 50.0, daysRemaining: 15),
      ]);

      await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text("50 credits expire in 15 days"), findsOneWidget);
    });

    testWidgets('ProfileScreen renders multiple credit expiry batches nudge', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      CreditService.instance.updateCredits(70.0);
      CreditService.instance.updateExpiryInfo(3, 70.0, [
        const CreditBatchExpiry(amount: 20.0, daysRemaining: 3),
        const CreditBatchExpiry(amount: 50.0, daysRemaining: 25),
      ]);

      await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text("Expiring Credits"), findsOneWidget);
      expect(find.text("20 credits in 3 days"), findsOneWidget);
      expect(find.text("50 credits in 25 days"), findsOneWidget);
    });

    testWidgets('ForgotPasswordScreen renders initial inputs and handles validation', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: ForgotPasswordScreen()));

      expect(find.text('Reset your password'), findsOneWidget);
      expect(find.text('Email address'), findsOneWidget);
      expect(find.text('Send reset code'), findsOneWidget);

      // Tap Send reset code with empty email
      await tester.tap(find.text('Send reset code'));
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsOneWidget);

      // Enter email without @
      await tester.enterText(find.widgetWithText(TextField, 'Email address'), 'invalidemail');
      await tester.tap(find.text('Send reset code'));
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
    });

    testWidgets('ForgotPasswordScreen accepts initialEmail parameter', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(
        home: ForgotPasswordScreen(initialEmail: 'test@example.com'),
      ));

      expect(find.text('test@example.com'), findsOneWidget);
    });
  });
}

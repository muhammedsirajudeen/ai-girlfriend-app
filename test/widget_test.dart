import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/screens/LoginScreen.dart';
import 'package:ai_girlfriend/screens/RegisterScreen.dart';
import 'package:ai_girlfriend/screens/EmailVerificationScreen.dart';
import 'package:ai_girlfriend/widgets/AdRewardDialog.dart';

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
  });

  group('LoginScreen Widget Tests', () {
    testWidgets('renders Username or Email field, Password, and buttons', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      expect(find.text("Welcome Back!"), findsOneWidget);
      expect(find.text("Username or Email"), findsOneWidget);
      expect(find.text("Enter your username or email"), findsOneWidget);
      expect(find.text("Password"), findsOneWidget);
      expect(find.text("Enter your password"), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, "Login"), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, "Register"), findsOneWidget);
    });

    testWidgets('validates empty identifier and password inputs', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      final loginBtn = find.widgetWithText(ElevatedButton, "Login");
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();

      expect(find.text("Username or email required"), findsOneWidget);
      expect(find.text("Password required"), findsOneWidget);
    });
  });

  group('RegisterScreen Widget Tests', () {
    testWidgets('renders Username, Email, Password, Confirm Password fields', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: RegisterScreen(),
        ),
      );

      expect(find.text("Register ✨"), findsOneWidget);
      expect(find.text("Username"), findsOneWidget);
      expect(find.text("Email"), findsOneWidget);
      expect(find.text("Password"), findsOneWidget);
      expect(find.text("Confirm Password"), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, "Register 💫"), findsOneWidget);
    });

    testWidgets('validates all required fields, email format and matching passwords', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: RegisterScreen(),
        ),
      );

      final registerBtn = find.widgetWithText(ElevatedButton, "Register 💫");
      await tester.ensureVisible(registerBtn);

      // Tap Register with empty inputs
      await tester.tap(registerBtn);
      await tester.pump();

      expect(find.text("Username required"), findsOneWidget);
      expect(find.text("Email required"), findsOneWidget);
      expect(find.text("Password required"), findsOneWidget);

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
    });
  });

  group('EmailVerificationScreen Widget Tests', () {
    testWidgets('renders email verification UI elements correctly', (WidgetTester tester) async {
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
      expect(find.widgetWithText(ElevatedButton, "Verify & Activate 💕"), findsOneWidget);
      expect(find.textContaining("Resend code in"), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, "Back to Login 🔙"), findsOneWidget);
    });

    testWidgets('validates 6-digit OTP requirement', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: EmailVerificationScreen(
            email: "test@example.com",
          ),
        ),
      );

      final verifyBtn = find.widgetWithText(ElevatedButton, "Verify & Activate 💕");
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

  group('AdRewardDialog Widget Tests', () {
    testWidgets('renders AdRewardDialog with sponsor and countdown', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AdRewardDialog(),
          ),
        ),
      );

      // Verify header and reward indicator
      expect(find.text("Featured Partner"), findsOneWidget);
      expect(find.text("Arikil AI Premium"), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      // Verify timer countdown text initially shows
      expect(find.textContaining("Reward in"), findsOneWidget);
    });
  });
}

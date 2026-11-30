import 'dart:convert';
import 'package:ai_girlfriend/services/ApiClient.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:dio/dio.dart';

class CreditBatchExpiry {
  final double amount;
  final int daysRemaining;
  final DateTime? expiresAt;

  const CreditBatchExpiry({
    required this.amount,
    required this.daysRemaining,
    this.expiresAt,
  });

  factory CreditBatchExpiry.fromJson(Map<String, dynamic> json) {
    return CreditBatchExpiry(
      amount: (json['amount'] as num?)?.toDouble() ??
          (json['remaining'] as num?)?.toDouble() ??
          (json['credits'] as num?)?.toDouble() ??
          0.0,
      daysRemaining: (json['expiryDaysRemaining'] as num?)?.toInt() ??
          (json['daysRemaining'] as num?)?.toInt() ??
          0,
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'amount': amount,
    'expiryDaysRemaining': daysRemaining,
    if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
  };
}

class User {
  final String id;
  final String? email;
  final bool isEmailVerified;
  final String username;
  final String password;
  final double creditBalance;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool paymentProcessing;
  final int v;
  final String? gender;
  final String? referralCode;
  final int referralCount;
  final double totalReferralCreditsEarned;
  final int? expiryDaysRemaining;
  final double? expiringCredits;
  final DateTime? nextCreditExpiryDate;
  final List<CreditBatchExpiry> expiringBatches;

  User({
    required this.id,
    this.email,
    this.isEmailVerified = false,
    required this.username,
    required this.password,
    required this.creditBalance,
    required this.createdAt,
    required this.updatedAt,
    required this.v,
    required this.paymentProcessing,
    this.gender,
    this.referralCode,
    this.referralCount = 0,
    this.totalReferralCreditsEarned = 0.0,
    this.expiryDaysRemaining,
    this.expiringCredits,
    this.nextCreditExpiryDate,
    this.expiringBatches = const [],
  });

  factory User.fromJson(Map<String, dynamic> json) {
    List<CreditBatchExpiry> parsedBatches = [];
    if (json['expiringBatches'] is List) {
      parsedBatches = (json['expiringBatches'] as List)
          .map((b) => CreditBatchExpiry.fromJson(b as Map<String, dynamic>))
          .where((b) => b.amount > 0 && b.daysRemaining > 0)
          .toList();
    } else if (json['creditBatches'] is List) {
      final now = DateTime.now();
      final batches = <CreditBatchExpiry>[];
      for (final b in json['creditBatches'] as List) {
        if (b is Map<String, dynamic>) {
          final remaining = (b['remaining'] as num?)?.toDouble() ?? 0.0;
          final expiresAtStr = b['expiresAt']?.toString();
          final expiresAt = expiresAtStr != null ? DateTime.tryParse(expiresAtStr) : null;
          if (remaining > 0 && expiresAt != null && expiresAt.isAfter(now)) {
            final diff = expiresAt.difference(now);
            final days = diff.inHours <= 0 ? 1 : (diff.inHours / 24).ceil();
            batches.add(CreditBatchExpiry(
              amount: remaining,
              daysRemaining: days <= 0 ? 1 : days,
              expiresAt: expiresAt,
            ));
          }
        }
      }
      batches.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
      parsedBatches = batches;
    }

    if (parsedBatches.isEmpty &&
        json['expiryDaysRemaining'] != null &&
        json['expiringCredits'] != null &&
        (json['expiringCredits'] as num).toDouble() > 0) {
      parsedBatches = [
        CreditBatchExpiry(
          amount: (json['expiringCredits'] as num).toDouble(),
          daysRemaining: (json['expiryDaysRemaining'] as num).toInt(),
          expiresAt: json['nextCreditExpiryDate'] != null
              ? DateTime.tryParse(json['nextCreditExpiryDate'].toString())
              : null,
        ),
      ];
    }

    return User(
      id: json['_id'] as String,
      email: json['email'] as String?,
      isEmailVerified: (json['isEmailVerified'] as bool?) ?? false,
      username: (json['username'] as String?) ?? '',
      password: (json['password'] as String?) ?? '',
      creditBalance: (json['creditBalance'] as num?)?.toDouble() ?? 0.0,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
      v: (json['__v'] as int?) ?? 0,
      paymentProcessing: (json['paymentProcessing'] as bool?) ?? false,
      gender: json['gender'] as String?,
      referralCode: json['referralCode'] as String?,
      referralCount: (json['referralCount'] as num?)?.toInt() ?? 0,
      totalReferralCreditsEarned:
          (json['totalReferralCreditsEarned'] as num?)?.toDouble() ?? 0.0,
      expiryDaysRemaining: (json['expiryDaysRemaining'] as num?)?.toInt(),
      expiringCredits: (json['expiringCredits'] as num?)?.toDouble(),
      nextCreditExpiryDate: json['nextCreditExpiryDate'] != null
          ? DateTime.tryParse(json['nextCreditExpiryDate'].toString())
          : null,
      expiringBatches: parsedBatches,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      if (email != null) 'email': email,
      'isEmailVerified': isEmailVerified,
      'username': username,
      'password': password,
      'creditBalance': creditBalance,
      if (expiryDaysRemaining != null) 'expiryDaysRemaining': expiryDaysRemaining,
      if (expiringCredits != null) 'expiringCredits': expiringCredits,
      if (nextCreditExpiryDate != null)
        'nextCreditExpiryDate': nextCreditExpiryDate!.toIso8601String(),
      if (expiringBatches.isNotEmpty)
        'expiringBatches': expiringBatches.map((b) => b.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      '__v': v,
      'paymentProcessing': paymentProcessing,
      if (gender != null) 'gender': gender,
      if (referralCode != null) 'referralCode': referralCode,
      'referralCount': referralCount,
      'totalReferralCreditsEarned': totalReferralCreditsEarned,
    };
  }
}

class ReferralInfo {
  final String referralCode;
  final String referralLink;
  final double creditBalance;
  final int referralCount;
  final double totalReferralCreditsEarned;
  final double rewardPerReferral;
  final double inviteeBonus;
  final double dailyShareBonus;
  final bool canClaimDailyShare;
  final DateTime? nextShareClaimAt;
  final List<ReferredFriend> recentReferrals;

  ReferralInfo({
    required this.referralCode,
    required this.referralLink,
    required this.creditBalance,
    required this.referralCount,
    required this.totalReferralCreditsEarned,
    required this.rewardPerReferral,
    required this.inviteeBonus,
    required this.dailyShareBonus,
    required this.canClaimDailyShare,
    this.nextShareClaimAt,
    this.recentReferrals = const [],
  });

  factory ReferralInfo.fromJson(Map<String, dynamic> json) {
    return ReferralInfo(
      referralCode: json['referralCode'] as String? ?? '',
      referralLink: json['referralLink'] as String? ?? '',
      creditBalance: (json['creditBalance'] as num?)?.toDouble() ?? 0.0,
      referralCount: (json['referralCount'] as num?)?.toInt() ?? 0,
      totalReferralCreditsEarned:
          (json['totalReferralCreditsEarned'] as num?)?.toDouble() ?? 0.0,
      rewardPerReferral: (json['rewardPerReferral'] as num?)?.toDouble() ?? 5.0,
      inviteeBonus: (json['inviteeBonus'] as num?)?.toDouble() ?? 5.0,
      dailyShareBonus: (json['dailyShareBonus'] as num?)?.toDouble() ?? 1.0,
      canClaimDailyShare: json['canClaimDailyShare'] as bool? ?? true,
      nextShareClaimAt: json['nextShareClaimAt'] != null
          ? DateTime.tryParse(json['nextShareClaimAt'] as String)
          : null,
      recentReferrals: (json['recentReferrals'] as List<dynamic>?)
              ?.map((item) => ReferredFriend.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class ReferredFriend {
  final String username;
  final bool isVerified;
  final DateTime? joinedAt;
  final double creditsEarned;

  ReferredFriend({
    required this.username,
    required this.isVerified,
    this.joinedAt,
    required this.creditsEarned,
  });

  factory ReferredFriend.fromJson(Map<String, dynamic> json) {
    return ReferredFriend(
      username: json['username'] as String? ?? 'Friend',
      isVerified: json['isVerified'] as bool? ?? false,
      joinedAt: json['joinedAt'] != null
          ? DateTime.tryParse(json['joinedAt'] as String)
          : null,
      creditsEarned: (json['creditsEarned'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class Payment {
  final String id;
  final String userId;
  final String username;
  final String productId;
  final String sessionId;
  final String? paymentId;
  final double amount;
  final String currency;
  final String status;
  final int credits;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime updatedAt;

  Payment({
    required this.id,
    required this.userId,
    required this.username,
    required this.productId,
    required this.sessionId,
    this.paymentId,
    required this.amount,
    required this.currency,
    required this.status,
    required this.credits,
    this.metadata,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['_id'] as String,
      userId: json['userId'] as String,
      username: json['username'] as String,
      productId: json['productId'] as String,
      sessionId: json['sessionId'] as String,
      paymentId: json['paymentId'] as String?,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      status: json['status'] as String,
      credits: json['credits'] as int,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}

class AuthResponse {
  final int statusCode;
  final String message;
  final String? token;
  final String? email;
  final String? username;
  final String? gender;
  final bool isEmailVerified;
  final int? retryAfter;

  AuthResponse({
    required this.statusCode,
    required this.message,
    this.token,
    this.email,
    this.username,
    this.gender,
    this.isEmailVerified = true,
    this.retryAfter,
  });

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
}

class RegistrationApis {
  Future<AuthResponse> requestPasswordReset(String email) async {
    try {
      final response = await ApiClient.dio.post(
        '/auth/forgot-password',
        data: json.encode({'email': email.trim()}),
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final message = response.data is Map<String, dynamic>
          ? response.data['message'] as String? ?? 'If an account exists for that email, a reset code has been sent.'
          : 'If an account exists for that email, a reset code has been sent.';
      return AuthResponse(statusCode: response.statusCode ?? 200, message: message, email: email.trim());
    } catch (e) {
      if (e is DioException) {
        final data = e.response?.data;
        return AuthResponse(statusCode: e.response?.statusCode ?? 500, message: data is Map<String, dynamic> ? data['message'] as String? ?? 'Unable to send reset code' : 'Unable to send reset code', email: email.trim(), retryAfter: data is Map<String, dynamic> ? data['retryAfter'] as int? : null);
      }
      return AuthResponse(statusCode: 500, message: 'Unable to send reset code: $e', email: email.trim());
    }
  }

  Future<AuthResponse> resetPassword({required String email, required String otp, required String newPassword}) async {
    try {
      final response = await ApiClient.dio.post(
        '/auth/reset-password',
        data: json.encode({'email': email.trim(), 'otp': otp.trim(), 'newPassword': newPassword}),
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final message = response.data is Map<String, dynamic> ? response.data['message'] as String? ?? 'Password reset successfully' : 'Password reset successfully';
      return AuthResponse(statusCode: response.statusCode ?? 200, message: message, email: email.trim());
    } catch (e) {
      if (e is DioException) {
        final data = e.response?.data;
        return AuthResponse(statusCode: e.response?.statusCode ?? 500, message: data is Map<String, dynamic> ? data['message'] as String? ?? 'Password reset failed' : 'Password reset failed', email: email.trim());
      }
      return AuthResponse(statusCode: 500, message: 'Password reset failed: $e', email: email.trim());
    }
  }

  Future<AuthResponse> loginUser(String identifier, String password) async {
    try {
      final trimmedIdentifier = identifier.trim();
      final data = json.encode({
        "identifier": trimmedIdentifier,
        "username": trimmedIdentifier,
        "password": password,
      });

      final response = await ApiClient.dio.post(
        '/auth/login',
        data: data,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200) {
        final token = response.data['token'] as String?;
        if (token != null) {
          await TokenStorage.saveToken(token);
        }
        return AuthResponse(
          statusCode: 200,
          message: "Login successful",
          token: token,
          email: response.data['user']?['email'] as String?,
          username: response.data['user']?['username'] as String?,
          gender: response.data['user']?['gender'] as String?,
          isEmailVerified: response.data['user']?['isEmailVerified'] ?? true,
        );
      }

      return AuthResponse(
        statusCode: response.statusCode ?? 500,
        message: response.statusMessage ?? "Login failed",
      );
    } catch (e) {
      if (e is DioException) {
        final statusCode = e.response?.statusCode ?? 500;
        final responseData = e.response?.data;
        String errorMessage = "Login failed";
        String? responseEmail;
        bool isVerified = true;

        if (responseData is Map<String, dynamic>) {
          errorMessage = responseData['message'] as String? ?? errorMessage;
          responseEmail = responseData['email'] as String?;
          if (responseData.containsKey('isEmailVerified')) {
            isVerified = responseData['isEmailVerified'] as bool? ?? true;
          }
        }

        return AuthResponse(
          statusCode: statusCode,
          message: errorMessage,
          email: responseEmail,
          isEmailVerified: isVerified,
        );
      }
      return AuthResponse(
        statusCode: 500,
        message: "An unexpected error occurred: $e",
      );
    }
  }

  Future<AuthResponse> registerUser({
    required String username,
    required String email,
    required String password,
    String? referralCode,
    String? gender,
  }) async {
    try {
      final payload = <String, dynamic>{
        "username": username.trim(),
        "email": email.trim(),
        "password": password,
      };

      if (referralCode != null && referralCode.trim().isNotEmpty) {
        payload["referralCode"] = referralCode.trim().toUpperCase();
      }

      if (gender != null && gender.trim().isNotEmpty) {
        payload["gender"] = gender.trim().toLowerCase();
      }

      final data = json.encode(payload);

      final response = await ApiClient.dio.post(
        '/auth/register',
        data: data,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      final responseData = response.data;
      String message = "Registration initiated";
      if (responseData is Map<String, dynamic> && responseData['message'] != null) {
        message = responseData['message'] as String;
      }

      return AuthResponse(
        statusCode: response.statusCode ?? 201,
        message: message,
        email: email.trim(),
        username: username.trim(),
        gender: gender?.trim().toLowerCase(),
      );
    } catch (e) {
      if (e is DioException) {
        final statusCode = e.response?.statusCode ?? 500;
        final responseData = e.response?.data;
        String errorMessage = "Registration failed";

        if (responseData is Map<String, dynamic> && responseData['message'] != null) {
          errorMessage = responseData['message'] as String;
        }

        return AuthResponse(
          statusCode: statusCode,
          message: errorMessage,
          email: email.trim(),
          username: username.trim(),
        );
      }
      return AuthResponse(
        statusCode: 500,
        message: "An unexpected error occurred: $e",
      );
    }
  }

  Future<AuthResponse> verifyOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final data = json.encode({
        "email": email.trim(),
        "otp": otp.trim(),
      });

      final response = await ApiClient.dio.post(
        '/auth/verify-otp',
        data: data,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      final responseData = response.data;
      String message = "Email verified successfully";
      if (responseData is Map<String, dynamic> && responseData['message'] != null) {
        message = responseData['message'] as String;
      }

      return AuthResponse(
        statusCode: response.statusCode ?? 200,
        message: message,
        email: email.trim(),
      );
    } catch (e) {
      if (e is DioException) {
        final statusCode = e.response?.statusCode ?? 500;
        final responseData = e.response?.data;
        String errorMessage = "Verification failed";

        if (responseData is Map<String, dynamic> && responseData['message'] != null) {
          errorMessage = responseData['message'] as String;
        }

        return AuthResponse(
          statusCode: statusCode,
          message: errorMessage,
          email: email.trim(),
        );
      }
      return AuthResponse(
        statusCode: 500,
        message: "An unexpected error occurred: $e",
      );
    }
  }

  Future<AuthResponse> resendOtp({
    required String email,
  }) async {
    try {
      final data = json.encode({
        "email": email.trim(),
      });

      final response = await ApiClient.dio.post(
        '/auth/resend-otp',
        data: data,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      final responseData = response.data;
      String message = "Verification code resent";
      int? retryAfter;

      if (responseData is Map<String, dynamic>) {
        if (responseData['message'] != null) {
          message = responseData['message'] as String;
        }
        if (responseData['retryAfter'] != null) {
          retryAfter = (responseData['retryAfter'] as num).toInt();
        }
      }

      return AuthResponse(
        statusCode: response.statusCode ?? 200,
        message: message,
        email: email.trim(),
        retryAfter: retryAfter,
      );
    } catch (e) {
      if (e is DioException) {
        final statusCode = e.response?.statusCode ?? 500;
        final responseData = e.response?.data;
        String errorMessage = "Failed to resend code";
        int? retryAfter;

        if (responseData is Map<String, dynamic>) {
          if (responseData['message'] != null) {
            errorMessage = responseData['message'] as String;
          }
          if (responseData['retryAfter'] != null) {
            retryAfter = (responseData['retryAfter'] as num).toInt();
          }
        }

        return AuthResponse(
          statusCode: statusCode,
          message: errorMessage,
          email: email.trim(),
          retryAfter: retryAfter,
        );
      }
      return AuthResponse(
        statusCode: 500,
        message: "An unexpected error occurred: $e",
      );
    }
  }

  /// Verifies the currently logged-in user's profile
  Future<User?> verifyProfile() async {
    try {
      // Get token from storage
      final token = await TokenStorage.getToken();
      if (token == null) {
        print("⚠️ No token found. User might not be logged in.");
        return null;
      }

      final response = await ApiClient.dio.get(
        '/auth/verify', // your verify endpoint
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        print("✅ Profile verified: ${response.data}");

        // Use response.data directly
        final userMap = response.data['user'] as Map<String, dynamic>;
        final user = User.fromJson(userMap);
        return user;
      } else {
        print("⚠️ Verification failed: ${response.statusMessage}");
        return null;
      }
    } catch (e) {
      print("❌ Error verifying profile: $e");
      return null;
    }
  }

  Future<void> paymentProcessing() async {
    try {
      // Get token from storage
      final token = await TokenStorage.getToken();
      if (token == null) {
        print("⚠️ No token found. User might not be logged in.");
        return null;
      }

      final response = await ApiClient.dio.put(
        '/auth/payment', // your verify endpoint
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        print("✅ Profile verified: ${response.data}");

        // Use response.data directly
      } else {
        print("⚠️ Verification failed: ${response.statusMessage}");
        return null;
      }
    } catch (e) {
      print("❌ Error verifying profile: $e");
      return null;
    }
  }

  /// Fetches user's payment transaction history
  Future<List<Payment>> fetchTransactions({int limit = 20, int offset = 0}) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        print("⚠️ No token found. User might not be logged in.");
        return [];
      }

      final response = await ApiClient.dio.get(
        '/payment/transactions?limit=$limit&offset=$offset',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        print("✅ Transactions fetched: ${response.data}");
        final payments = (response.data['payments'] as List)
            .map((p) => Payment.fromJson(p as Map<String, dynamic>))
            .toList();
        return payments;
      } else {
        print("⚠️ Failed to fetch transactions: ${response.statusMessage}");
        return [];
      }
    } catch (e) {
      print("❌ Error fetching transactions: $e");
      return [];
    }
  }

  /// Refreshes user's credit balance
  Future<Map<String, dynamic>?> refreshCredits() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        print("⚠️ No token found. User might not be logged in.");
        return null;
      }

      final response = await ApiClient.dio.get(
        '/user/refresh-credits',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        print("✅ Credits refreshed: ${response.data}");
        return {
          'creditBalance': (response.data['creditBalance'] as num).toDouble(),
          'paymentProcessing': response.data['paymentProcessing'] as bool,
          'expiryDaysRemaining': (response.data['expiryDaysRemaining'] as num?)?.toInt(),
          'expiringCredits': (response.data['expiringCredits'] as num?)?.toDouble(),
          'nextCreditExpiryDate': response.data['nextCreditExpiryDate'] as String?,
          'expiringBatches': response.data['expiringBatches'],
        };
      } else {
        print("⚠️ Failed to refresh credits: ${response.statusMessage}");
        return null;
      }
    } catch (e) {
      print("❌ Error refreshing credits: $e");
      return null;
    }
  }

  /// Claims +0.5 free credits by watching an ad
  Future<Map<String, dynamic>?> claimAdReward() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        print("⚠️ No token found. User might not be logged in.");
        return null;
      }

      final response = await ApiClient.dio.post(
        '/user/reward-ad',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        print("✅ Ad reward credited: ${response.data}");
        return {
          'creditBalance': (response.data['creditBalance'] as num).toDouble(),
          'creditsEarned': (response.data['creditsEarned'] as num).toDouble(),
          'message': response.data['message'] as String? ?? "Reward granted!",
        };
      } else {
        print("⚠️ Failed to claim ad reward: ${response.statusMessage}");
        return null;
      }
    } catch (e) {
      print("❌ Error claiming ad reward: $e");
      return null;
    }
  }

  /// Fetches referral details, link, stats, and referred friends
  Future<ReferralInfo?> getReferralInfo() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        print("⚠️ No token found.");
        return null;
      }

      final response = await ApiClient.dio.get(
        '/user/referral',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return ReferralInfo.fromJson(response.data as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      print("❌ Error fetching referral info: $e");
      return null;
    }
  }

  /// Claims the daily +1 share reward (limited to once per 24 hours)
  Future<Map<String, dynamic>?> claimDailyShareReward() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        print("⚠️ No token found.");
        return null;
      }

      final response = await ApiClient.dio.post(
        '/user/referral/claim-share',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return {
          'success': true,
          'creditBalance': (response.data['creditBalance'] as num?)?.toDouble() ?? 0.0,
          'creditsEarned': (response.data['creditsEarned'] as num?)?.toDouble() ?? 1.0,
          'message': response.data['message'] as String? ?? "Shared successfully! +1 Credit added.",
          'nextShareClaimAt': response.data['nextShareClaimAt'] as String?,
        };
      }
      return null;
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 429) {
        final data = e.response?.data;
        return {
          'success': false,
          'cooldown': true,
          'message': data is Map<String, dynamic>
              ? (data['message'] as String? ?? "Daily share reward already claimed.")
              : "Daily share reward already claimed.",
          'nextShareClaimAt': data is Map<String, dynamic> ? data['nextShareClaimAt'] : null,
        };
      }
      print("❌ Error claiming daily share reward: $e");
      return null;
    }
  }
}

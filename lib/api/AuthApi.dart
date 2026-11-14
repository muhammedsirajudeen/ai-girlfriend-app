import 'dart:convert';
import 'package:ai_girlfriend/services/ApiClient.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:dio/dio.dart';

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
  });

  factory User.fromJson(Map<String, dynamic> json) {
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
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      '__v': v,
      'paymentProcessing': paymentProcessing,
    };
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
  final bool isEmailVerified;
  final int? retryAfter;

  AuthResponse({
    required this.statusCode,
    required this.message,
    this.token,
    this.email,
    this.username,
    this.isEmailVerified = true,
    this.retryAfter,
  });

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
}

class RegistrationApis {
  Future<AuthResponse> loginUser(String identifier, String password) async {
    try {
      final data = json.encode({
        "identifier": identifier.trim(),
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
  }) async {
    try {
      final data = json.encode({
        "username": username.trim(),
        "email": email.trim(),
        "password": password,
      });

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

  /// Claims +2 free credits by watching an ad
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
}

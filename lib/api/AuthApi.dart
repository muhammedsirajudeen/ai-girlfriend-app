import 'dart:convert';
import 'package:ai_girlfriend/services/ApiClient.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:dio/dio.dart';

class User {
  final String id;
  final String username;
  final String password;
  final double creditBalance;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool paymentProcessing;
  final int v;

  User({
    required this.id,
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
      username: json['username'] as String,
      password: json['password'] as String,
      creditBalance: (json['creditBalance'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      v: json['__v'] as int,
      paymentProcessing: json['paymentProcessing'] as bool,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'username': username,
      'password': password,
      'creditBalance': creditBalance,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      '__v': v,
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

class RegistrationApis {
  Future<int> loginUser(String username, String password) async {
    try {
      final data = json.encode({"username": username, "password": password});

      final response = await ApiClient.dio.post(
        '/auth/login',
        data: data,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200) {
        print("✅ Login Success: ${json.encode(response.data)}");
        final token = response.data['token'];
        TokenStorage.saveToken(token);
        print("the token is $token");
      } else {
        print("⚠️ Login Failed: ${response.statusMessage}");
      }
      return response.statusCode ?? 500;
    } catch (e) {
      print("❌ Error during login: $e");
      return (e as DioException).response?.statusCode ?? 500;
    }
  }

  Future<int> registerUser(String username, String password) async {
    try {
      final data = json.encode({"username": username, "password": password});

      final response = await ApiClient.dio.post(
        '/auth/register',
        data: data,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 201) {
        print("✅ Login Success: ${json.encode(response.data)}");
      } else {
        print("⚠️ Login Failed: ${response.statusMessage}");
      }
      return response.statusCode ?? 500;
    } catch (e) {
      final DioException _dioError = e as DioException;
      print("❌ Error during register: $_dioError");
      return _dioError.response?.statusCode ?? 500;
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
}

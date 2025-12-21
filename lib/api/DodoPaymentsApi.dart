import 'dart:convert';
import 'package:ai_girlfriend/services/ApiClient.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:dio/dio.dart';

class CheckoutSessionResponse {
  final String checkoutUrl;
  final String sessionId;

  CheckoutSessionResponse({
    required this.checkoutUrl,
    required this.sessionId,
  });

  factory CheckoutSessionResponse.fromJson(Map<String, dynamic> json) {
    return CheckoutSessionResponse(
      checkoutUrl: json['checkout_url'] as String,
      sessionId: json['session_id'] as String,
    );
  }
}

class DodoPaymentsApi {
  /// Creates a checkout session for the given product ID
  /// Returns CheckoutSessionResponse with checkout URL and session ID
  /// Throws DioException on error
  Future<CheckoutSessionResponse> createCheckoutSession({
    required String productId,
    String? username,
  }) async {
    try {
      // Get token from storage
      final token = await TokenStorage.getToken();
      if (token == null) {
        throw Exception("No authentication token found");
      }

      // Prepare request body
      final Map<String, dynamic> requestBody = {
        'product_id': productId,
      };

      // Add username if present
      if (username != null && username.trim().isNotEmpty) {
        requestBody['username'] = username;
      }

      final response = await ApiClient.dio.post(
        '/payment/create-checkout',
        data: json.encode(requestBody),
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        print("✅ Checkout session created: ${response.data}");
        return CheckoutSessionResponse.fromJson(
          response.data as Map<String, dynamic>,
        );
      } else {
        throw Exception("Failed to create checkout session: ${response.statusMessage}");
      }
    } on DioException catch (e) {
      print("❌ Error creating checkout session: ${e.message}");
      if (e.response != null) {
        print("Response data: ${e.response?.data}");
        throw Exception(
          e.response?.data['message'] ?? "Failed to create checkout session",
        );
      }
      rethrow;
    } catch (e) {
      print("❌ Unexpected error: $e");
      rethrow;
    }
  }
}

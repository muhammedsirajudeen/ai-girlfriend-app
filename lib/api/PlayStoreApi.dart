import 'dart:convert';
import 'package:ai_girlfriend/services/ApiClient.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:dio/dio.dart';

class PlayStoreVerifyResponse {
  final bool isSuccess;
  final String message;
  final double creditBalance;
  final double creditsAdded;
  final String? paymentId;
  final String? orderId;

  PlayStoreVerifyResponse({
    required this.isSuccess,
    required this.message,
    required this.creditBalance,
    required this.creditsAdded,
    this.paymentId,
    this.orderId,
  });

  factory PlayStoreVerifyResponse.fromJson(Map<String, dynamic> json) {
    return PlayStoreVerifyResponse(
      isSuccess: (json['success'] as bool?) ?? true,
      message: (json['message'] as String?) ?? "Purchase verified successfully!",
      creditBalance: (json['creditBalance'] as num?)?.toDouble() ?? 0.0,
      creditsAdded: (json['creditsAdded'] as num?)?.toDouble() ?? 0.0,
      paymentId: json['paymentId'] as String?,
      orderId: json['orderId'] as String?,
    );
  }
}

class PlayStoreApi {
  /// Verifies a Google Play Store in-app purchase with the backend
  Future<PlayStoreVerifyResponse> verifyPurchase({
    required String productId,
    required String purchaseToken,
    String? orderId,
    String? packageName,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        throw Exception("No authentication token found. Please log in.");
      }

      final payload = {
        'productId': productId,
        'purchaseToken': purchaseToken,
        if (orderId != null) 'orderId': orderId,
        if (packageName != null) 'packageName': packageName,
      };

      final response = await ApiClient.dio.post(
        '/payment/playstore/verify',
        data: json.encode(payload),
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return PlayStoreVerifyResponse.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw Exception(response.data?['message'] ?? "Purchase verification failed");
      }
    } on DioException catch (e) {
      final errorMsg = e.response?.data is Map<String, dynamic>
          ? (e.response?.data['message'] as String? ?? e.message)
          : e.message;
      throw Exception(errorMsg ?? "Network error during verification");
    }
  }
}

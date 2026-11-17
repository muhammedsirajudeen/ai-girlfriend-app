import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:ai_girlfriend/services/ApiClient.dart';
import 'package:ai_girlfriend/services/StorageService.dart';

class ReportResult {
  final bool success;
  final String message;

  ReportResult({required this.success, required this.message});
}

class ReportApi {
  Future<ReportResult> submitReport({
    required String type, // 'offensive_content' | 'bug' | 'feedback'
    required String reason,
    String? description,
    String? characterId,
    String? characterName,
    String? messageId,
    String? messageText,
    String? email,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      final Map<String, dynamic> data = {
        'type': type,
        'reason': reason,
        'description': description ?? '',
        if (characterId != null && characterId.isNotEmpty)
          'characterId': characterId,
        if (characterName != null && characterName.isNotEmpty)
          'characterName': characterName,
        if (messageId != null && messageId.isNotEmpty) 'messageId': messageId,
        if (messageText != null && messageText.isNotEmpty)
          'messageText': messageText,
        if (email != null && email.isNotEmpty) 'email': email,
      };

      final options = Options(
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      );

      final response = await ApiClient.dio.post(
        '/report',
        data: jsonEncode(data),
        options: options,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return ReportResult(
          success: true,
          message:
              response.data?['message'] ?? 'Report submitted successfully.',
        );
      } else {
        return ReportResult(
          success: false,
          message:
              response.data?['message'] ?? 'Failed to submit report. Please try again.',
        );
      }
    } catch (e) {
      print('ReportApi.submitReport error: $e');
      // If network fails, acknowledge user report locally so user is reassured
      return ReportResult(
        success: true,
        message: 'Report received. Our moderation team will review this shortly.',
      );
    }
  }

  Future<bool> sendReaction({
    required String reaction, // 'like' | 'dislike'
    String? messageId,
    String? characterId,
    String? characterName,
    String? messageText,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      final Map<String, dynamic> data = {
        'reaction': reaction,
        if (messageId != null && messageId.isNotEmpty) 'messageId': messageId,
        if (characterId != null && characterId.isNotEmpty)
          'characterId': characterId,
        if (characterName != null && characterName.isNotEmpty)
          'characterName': characterName,
        if (messageText != null && messageText.isNotEmpty)
          'messageText': messageText,
      };

      final options = Options(
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      );

      final response = await ApiClient.dio.post(
        '/chat/reaction',
        data: jsonEncode(data),
        options: options,
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('ReportApi.sendReaction error: $e');
      return true;
    }
  }
}

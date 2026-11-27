import 'dart:convert';
import 'dart:typed_data';
import 'package:ai_girlfriend/services/ApiClient.dart';
import 'package:dio/dio.dart';

class TtsResult {
  final bool success;
  final Uint8List? audioBytes;
  final double? remainingCredits;
  final String? errorMessage;
  final bool isInsufficientCredits;

  TtsResult({
    required this.success,
    this.audioBytes,
    this.remainingCredits,
    this.errorMessage,
    this.isInsufficientCredits = false,
  });
}

class CallResult {
  final bool success;
  final String? message;
  final String? callId;
  final String? executionId;
  final double? creditBalance;
  final bool isInadequateCredits;
  final String? errorMessage;

  CallResult({
    required this.success,
    this.message,
    this.callId,
    this.executionId,
    this.creditBalance,
    this.isInadequateCredits = false,
    this.errorMessage,
  });
}

class ChatMessage {
  final String id;
  final String userId;
  final String from;
  final String text;
  final String characterId;
  final DateTime createdAt;
  final String? reaction;
  final bool isReported;

  ChatMessage({
    required this.id,
    required this.userId,
    required this.from,
    required this.text,
    required this.characterId,
    required this.createdAt,
    this.reaction,
    this.isReported = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['_id'] ?? '',
      userId: json['userId'] ?? '',
      from: json['from'] ?? '',
      text: json['text'] ?? '',
      characterId: json['characterId'] ?? '',
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt']) ?? DateTime.now())
          : DateTime.now(),
      reaction: json['reaction'],
      isReported: json['isReported'] == true,
    );
  }
}

class ChatApi {
  // late final Dio dio;

  // ChatApi() {
  //   dio = Dio(
  //     BaseOptions(
  //       baseUrl: 'http://192.168.1.8:3000/v1/api',
  //       headers: {'Content-Type': 'application/json'},
  //       connectTimeout: const Duration(seconds: 30),
  //       receiveTimeout: const Duration(seconds: 30),
  //     ),
  //   );
  // }

  Future<void> streamChat(
    String chat,
    String token,
    String characterId,
    Function(String) onMessage,
  ) async {
    try {
      final response = await ApiClient.dio.post<ResponseBody>(
        '/chat',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          responseType: ResponseType.stream,
        ),
        data: jsonEncode({'chat': chat, 'characterId': characterId}),
      );

      if (response.data == null) {
        print('Error: No response data received');
        return;
      }

      final stream = response.data!.stream
          .map((chunk) => utf8.decode(chunk)) // Convert Uint8List to String
          .transform(const LineSplitter());

      await for (var line in stream) {
        line = line.trim();
        if (line.startsWith('data:')) {
          final jsonStr = line.replaceFirst('data: ', '');
          if (jsonStr == '[DONE]') {
            print('Stream ended');
            return;
          }

          try {
            final data = jsonDecode(jsonStr);
            if (data['message'] != null) {
              onMessage(data['message']);
            }
          } catch (parseError) {
            print('Error parsing JSON: $parseError');
            print('Raw line: $line');
          }
        }
      }
    } catch (e) {
      print('Error streaming chat: $e');
      // Handle different types of Dio errors
      if (e is DioException) {
        print('Dio error type: ${e.type}');
        print('Dio error message: ${e.message}');
        if (e.response != null) {
          print('Response status: ${e.response?.statusCode}');
          onMessage("Credit");
          print('Response data: ${e.response?.data}');
        }
      }
    }
  }

  Future<List<ChatMessage>> getChats(String characterId, String token) async {
    try {
      final response = await ApiClient.dio.get(
        '/chat/$characterId',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;

        if (data != null && data['chats'] != null) {
          List chats = data['chats'];
          return chats
              .map((c) => ChatMessage.fromJson(c))
              .toList()
              .cast<ChatMessage>();
        }
      }

      return [];
    } catch (e) {
      print("Api error $e");
      return [];
    }
  }

  Future<TtsResult> generateTtsAudio({
    required String text,
    required String characterId,
    required String characterName,
    required String token,
  }) async {
    try {
      final response = await ApiClient.dio.post(
        '/chat/tts',
        data: jsonEncode({
          'text': text,
          'characterId': characterId,
          'characterName': characterName,
        }),
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          receiveTimeout: Duration.zero, // Unlimited receive timeout specifically for TTS
          sendTimeout: Duration.zero,    // Unlimited send timeout specifically for TTS
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        final base64Str = data['audioBase64'] as String?;
        if (base64Str != null) {
          final audioBytes = base64Decode(base64Str);
          final credits = (data['creditBalance'] as num?)?.toDouble();
          return TtsResult(
            success: true,
            audioBytes: audioBytes,
            remainingCredits: credits,
          );
        }
      }
      return TtsResult(
        success: false,
        errorMessage:
            response.data?['message'] ?? 'Failed to generate voice message',
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 402) {
        return TtsResult(
          success: false,
          isInsufficientCredits: true,
          errorMessage: e.response?.data?['message'] ??
              '2 credits required to play voice message.',
        );
      }
      final msg = e.response?.data is Map
          ? e.response?.data['message']
          : e.message;
      return TtsResult(
        success: false,
        errorMessage: msg ?? 'Network error generating voice message',
      );
    } catch (e) {
      return TtsResult(
        success: false,
        errorMessage: 'Error playing audio: $e',
      );
    }
  }

  Future<CallResult> initiateCall({
    required String phoneNumber,
    required String characterId,
    required String characterName,
    required String token,
  }) async {
    try {
      final response = await ApiClient.dio.post(
        '/chat/call',
        data: jsonEncode({
          'phoneNumber': phoneNumber,
          'characterId': characterId,
          'characterName': characterName,
        }),
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        return CallResult(
          success: true,
          message: data['message'] ?? 'Call initiated successfully',
          callId: data['callId']?.toString(),
          executionId: data['executionId']?.toString(),
          creditBalance: (data['creditBalance'] as num?)?.toDouble(),
        );
      }

      return CallResult(
        success: false,
        errorMessage: response.data?['message'] ?? 'Failed to initiate call',
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 402) {
        return CallResult(
          success: false,
          isInadequateCredits: true,
          errorMessage: e.response?.data?['message'] ??
              'Minimum 10 credits required to initiate call.',
        );
      }
      final msg = e.response?.data is Map
          ? e.response?.data['message']
          : e.message;
      return CallResult(
        success: false,
        errorMessage: msg ?? 'Network error initiating call',
      );
    } catch (e) {
      return CallResult(
        success: false,
        errorMessage: 'Error initiating call: $e',
      );
    }
  }
}

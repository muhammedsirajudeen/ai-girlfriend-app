import 'dart:convert';
import 'package:ai_girlfriend/services/ApiClient.dart';
import 'package:dio/dio.dart';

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
}

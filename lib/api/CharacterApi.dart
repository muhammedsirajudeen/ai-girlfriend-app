import 'package:ai_girlfriend/services/ApiClient.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:dio/dio.dart';

class Character {
  final String id;
  final String userId;
  final String characterName;
  final String characterPhoto;
  List<String> tags;
  bool isOnline;
  bool hasNewMessage;

  Character({
    required this.id,
    required this.userId,
    required this.characterName,
    required this.characterPhoto,
    this.isOnline = false,
    this.hasNewMessage = false,
    required this.tags,
  });

  factory Character.fromJson(Map<String, dynamic> json) {
    return Character(
      id: json['_id'] as String,
      userId: json['userid'] as String,
      characterName: json['characterName'] as String,
      characterPhoto: json['characterPhoto'] as String,
      isOnline: false,
      hasNewMessage: false,
      tags:
          (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "_id": id,
      "userid": userId,
      "characterName": characterName,
      "characterPhoto": characterPhoto,
      "tags": tags,
    };
  }
}

class CharacterApi {
  Future<List<Character>> getCharacters() async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null || token.isEmpty) {
        print("❌ No auth token found in SharedPreferences");
        return [];
      }

      final response = await ApiClient.dio.get(
        '/character',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200) {
        print("✅ Response: ${response.data}");

        final charactersJson = response.data['characters'] as List;
        final characters = charactersJson
            .map((char) => Character.fromJson(char))
            .toList();

        return characters;
      } else {
        print("⚠️ Failed with status: ${response.statusCode}");
        return [];
      }
    } catch (e) {
      print("❌ Error in fetching characters: $e");
      return [];
    }
  }

  Future<int> updateCharacter(String id, String name, List<String> tags) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null || token.isEmpty) {
        print("❌ No auth token found in SharedPreferences");
        return 401;
      }

      final response = await ApiClient.dio.put(
        '/character/$id', // assuming backend expects character id in URL
        data: {"characterName": name, "tags": tags},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200) {
        print("✅ Character updated: ${response.data}");
        return 200;
      } else {
        print("⚠️ Failed with status: ${response.statusCode}");
        return response.statusCode ?? 500;
      }
    } on DioException catch (dioError) {
      // Handle Dio-specific errors (network, server responses, etc.)
      if (dioError.response != null) {
        final statusCode = dioError.response!.statusCode ?? 500;
        print(
          "❌ DioException with status $statusCode: ${dioError.response!.data}",
        );
        return statusCode;
      } else {
        // Network error or other Dio error without response
        print("❌ DioException without response: ${dioError.message}");
        return 500;
      }
    } catch (e) {
      // Handle any other unexpected errors
      print("❌ Unexpected error when updating character: $e");
      return 500;
    }
  }
}

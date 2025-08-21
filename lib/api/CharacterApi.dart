import 'package:ai_girlfriend/services/ApiClient.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:dio/dio.dart';

class Character {
  final String id;
  final String userId;
  final String characterName;
  final String characterPhoto;
  bool isOnline;
  bool hasNewMessage;

  Character({
    required this.id,
    required this.userId,
    required this.characterName,
    required this.characterPhoto,
    this.isOnline = false,
    this.hasNewMessage = false,
  });

  factory Character.fromJson(Map<String, dynamic> json) {
    return Character(
      id: json['_id'] as String,
      userId: json['userid'] as String,
      characterName: json['characterName'] as String,
      characterPhoto: json['characterPhoto'] as String,
      isOnline: false,
      hasNewMessage: false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "_id": id,
      "userid": userId,
      "characterName": characterName,
      "characterPhoto": characterPhoto,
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

        // Extract characters array only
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
}

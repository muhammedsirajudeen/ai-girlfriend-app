// widgets/character_avatar_list.dart
import 'package:ai_girlfriend/api/CharacterApi.dart';
import 'package:ai_girlfriend/widgets/AddNewCharacter.dart';
import 'package:ai_girlfriend/widgets/CharacterAvatarItem.dart';
import 'package:ai_girlfriend/widgets/UtilityWidgets.dart';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/main.dart';
import 'package:ai_girlfriend/screens/ChatScreen.dart';

class CharacterAvatarList extends StatelessWidget {
  final List<Character> characters;

  const CharacterAvatarList({super.key, required this.characters});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: characters.length + 1, // +1 for plus button
        itemBuilder: (context, index) {
          // Plus button at the beginning
          if (index == 0) {
            return const AddNewCharacterButton();
          }

          // Character avatars
          final character = characters[index - 1]; // -1 because of plus button
          final gradient = GradientHelper.getGradientForIndex(index - 1);

          return CharacterAvatarItem(
            character: character,
            gradient: gradient,
            onTap: () => _navigateToChat(context, character),
          );
        },
      ),
    );
  }

  void _navigateToChat(BuildContext context, Character character) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => ChatScreen(
          characterName: character.characterName,
          imageAsset: character.characterPhoto,
          id: character.id,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          var begin = const Offset(0.0, 1.0);
          var end = Offset.zero;
          var curve = Curves.ease;
          var tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }
}

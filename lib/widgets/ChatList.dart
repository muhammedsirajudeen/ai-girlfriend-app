// widgets/chat_list.dart
import 'package:ai_girlfriend/api/CharacterApi.dart';
import 'package:ai_girlfriend/widgets/ChatRow.dart';
import 'package:ai_girlfriend/widgets/UtilityWidgets.dart';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/main.dart';

class ChatList extends StatelessWidget {
  final List<Character> characters;
  final Animation<double> pulseAnimation;

  const ChatList({
    super.key,
    required this.characters,
    required this.pulseAnimation,
  });

  @override
  Widget build(BuildContext context) {
    if (characters.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.pinkAccent),
      );
    }

    return ListView.builder(
      itemCount: characters.length,
      itemBuilder: (context, index) {
        final character = characters[index];
        final gradient = GradientHelper.getGradientForIndex(index);

        return ChatRow(
          character: character,
          gradient: gradient,
          index: index,
          pulseAnimation: pulseAnimation,
        );
      },
    );
  }
}

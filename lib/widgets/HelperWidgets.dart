import 'package:flutter/material.dart';
import 'package:ai_girlfriend/main.dart';

// widgets/online_status_indicator.dart
import 'package:ai_girlfriend/api/CharacterApi.dart';
import 'package:flutter/material.dart';

class OnlineStatusIndicator extends StatelessWidget {
  const OnlineStatusIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: const BoxDecoration(
        color: Colors.green,
        shape: BoxShape.circle,
        border: Border(
          left: BorderSide(color: Colors.white, width: 2),
          top: BorderSide(color: Colors.white, width: 2),
          right: BorderSide(color: Colors.white, width: 2),
          bottom: BorderSide(color: Colors.white, width: 2),
        ),
      ),
    );
  }
}

// widgets/character_avatar_with_status.dart

class CharacterAvatarWithStatus extends StatelessWidget {
  final Character character;
  final LinearGradient gradient;

  const CharacterAvatarWithStatus({
    super.key,
    required this.character,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            gradient.colors.first.withOpacity(0.8),
            gradient.colors.last.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Stack(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.transparent,
            child: CircleAvatar(
              radius: 28,
              backgroundImage: NetworkImage(character.characterPhoto),
            ),
          ),
          if (character.isOnline)
            const Positioned(
              right: 0,
              bottom: 0,
              child: OnlineStatusIndicator(),
            ),
        ],
      ),
    );
  }
}

// widgets/chat_content.dart

class ChatContent extends StatelessWidget {
  final Character character;

  const ChatContent({super.key, required this.character});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          character.characterName,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          character.hasNewMessage
              ? 'Hai Chetta Sugamano? ✨'
              : 'Tap to start chatting ✨',
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 14,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }
}

// widgets/chat_trailing.dart

class ChatTrailing extends StatelessWidget {
  final bool hasNewMessage;

  const ChatTrailing({super.key, required this.hasNewMessage});

  @override
  Widget build(BuildContext context) {
    if (hasNewMessage) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.pinkAccent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'New',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    return Icon(
      Icons.arrow_forward_ios,
      color: Colors.white.withOpacity(0.7),
      size: 18,
    );
  }
}

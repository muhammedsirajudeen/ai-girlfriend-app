// widgets/chat_row.dart
import 'package:ai_girlfriend/api/CharacterApi.dart';
import 'package:ai_girlfriend/widgets/HelperWidgets.dart';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/main.dart';
import 'package:ai_girlfriend/screens/ChatScreen.dart';

class ChatRow extends StatelessWidget {
  final Character character;
  final LinearGradient gradient;
  final int index;
  final Animation<double> pulseAnimation;

  const ChatRow({
    super.key,
    required this.character,
    required this.gradient,
    required this.index,
    required this.pulseAnimation,
  });

  void _navigateToChat(BuildContext context) {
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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseAnimation,
      builder: (context, child) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          child: GestureDetector(
            onTap: () => _navigateToChat(context),
            child: Transform.scale(
              scale: pulseAnimation.value * 0.02 + 0.98,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: gradient.colors.first.withOpacity(0.3),
                      blurRadius: 15,
                      spreadRadius: 2,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CharacterAvatarWithStatus(
                      character: character,
                      gradient: gradient,
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: ChatContent(character: character)),
                    ChatTrailing(hasNewMessage: character.hasNewMessage),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

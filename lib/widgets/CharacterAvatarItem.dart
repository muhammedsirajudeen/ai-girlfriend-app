// widgets/character_avatar_item.dart
import 'package:ai_girlfriend/api/CharacterApi.dart';
import 'package:ai_girlfriend/widgets/HelperWidgets.dart';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/main.dart';

class CharacterAvatarItem extends StatelessWidget {
  final Character character;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const CharacterAvatarItem({
    super.key,
    required this.character,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 16),
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: gradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: gradient.colors.first.withOpacity(0.4),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 40,
                backgroundColor: Colors.transparent,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundImage: NetworkImage(character.characterPhoto),
                    ),

                    // ✅ Online Status Dot (bottom-right)
                    if (character.isOnline)
                      const Positioned(
                        right: 0,
                        bottom: 0,
                        child: OnlineStatusIndicator(),
                      ),

                    // ✅ Pencil Icon Badge (bottom-left)
                    Positioned(
                      left: 0,
                      bottom: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: gradient, // same gradient as avatar border
                          boxShadow: [
                            BoxShadow(
                              color: gradient.colors.first.withOpacity(0.5),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(3),
                        child: const Icon(
                          Icons.edit,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 80,
              child: Text(
                character.characterName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

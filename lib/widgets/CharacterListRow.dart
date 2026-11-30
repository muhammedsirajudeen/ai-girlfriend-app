// widgets/character_avatar_list.dart
import 'package:ai_girlfriend/api/CharacterApi.dart';
import 'package:ai_girlfriend/screens/HomeScreen.dart';
import 'package:ai_girlfriend/screens/ProfileScreen.dart';
import 'package:ai_girlfriend/widgets/AddNewCharacter.dart';
import 'package:ai_girlfriend/widgets/AdRewardDialog.dart';
import 'package:ai_girlfriend/widgets/CharacterAvatarItem.dart';
import 'package:ai_girlfriend/widgets/ReferralShareDialog.dart';
import 'package:ai_girlfriend/widgets/UtilityWidgets.dart';
import 'package:flutter/material.dart';
import 'package:dotted_border/dotted_border.dart';
import 'dart:ui'; // For ImageFilter.blur

class CharacterAvatarList extends StatelessWidget {
  final List<Character> characters;
  final VoidCallback onUpdated;
  final _CharacterApi = CharacterApi();

  CharacterAvatarList({
    super.key,
    required this.characters,
    required this.onUpdated,
  });
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: characters.length + 1, // +1 for plus button
        itemBuilder: (context, index) {
          if (index == 0) {
            return const AddNewCharacterButton();
          }

          final character = characters[index - 1]; // -1 for plus button
          final gradient = GradientHelper.getGradientForIndex(index - 1);

          return CharacterAvatarItem(
            character: character,
            gradient: gradient,
            onTap: () => _showEditCharacterModal(context, character),
          );
        },
      ),
    );
  }

  void _showCreditPopup(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Credits Exhausted 💔",
          style: TextStyle(
            color: Colors.pinkAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          "Your credits have been exhausted. Please recharge to continue chatting!",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text("Later", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE91E63),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.play_circle_fill, size: 18),
            label: const Text("Watch Ad (+0.5)"),
            onPressed: () {
              Navigator.pop(context);
              AdRewardDialog.show(
                context,
                onRewardEarned: (newBalance) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Earned +0.5 credits! Balance: $newBalance"),
                      backgroundColor: Colors.pinkAccent,
                    ),
                  );
                  onUpdated();
                },
              );
            },
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00BCD4),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.share, size: 18),
            label: const Text("Invite (+5)"),
            onPressed: () {
              Navigator.pop(context);
              ReferralShareDialog.show(context, onCreditsUpdated: onUpdated);
            },
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.of(context, rootNavigator: true).pop();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
            child: const Text("Recharge"),
          ),
        ],
      ),
    );
  }

  void _showEditCharacterModal(BuildContext context, Character character) {
    final TextEditingController nameController = TextEditingController(
      text: character.characterName,
    );

    final List<String> allTraits = [
      "Funny",
      "Caring",
      "Smart",
      "Adventurous",
      "Romantic",
      "Serious",
      "Beautiful",
      "Bold",
      "Soft",
    ];
    final ValueNotifier<List<String>> selectedTraits = ValueNotifier(
      List.from(character.tags ?? []),
    );

    final ValueNotifier<bool> isLoading = ValueNotifier(false);
    final _formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black87,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        // Use a different variable name for modal context
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(modalContext).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 24,
          ),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      height: 5,
                      width: 40,
                      decoration: BoxDecoration(
                        color: Colors.grey[600],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 🔹 Avatar with blur + overlay (centered)
                  Center(
                    child: GestureDetector(
                      onTap: () {
                        // Show "Coming Soon" modal instead of just snackbar
                        showDialog(
                          context: modalContext,
                          builder: (ctx) {
                            return AlertDialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              backgroundColor: Colors.black87,
                              title: const Text(
                                "Coming Soon",
                                style: TextStyle(color: Colors.white),
                              ),
                              content: const Text(
                                "Avatar editing feature is coming soon!",
                                style: TextStyle(color: Colors.white70),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text(
                                    "OK",
                                    style: TextStyle(color: Colors.pinkAccent),
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(60),
                            child: ImageFiltered(
                              imageFilter: ImageFilter.blur(
                                sigmaX: 4,
                                sigmaY: 4,
                              ),
                              child: Image.network(
                                character.characterPhoto,
                                height: 100,
                                width: 100,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Container(
                            height: 100,
                            width: 100,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(60),
                              color: Colors.black.withOpacity(0.4),
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white70,
                              size: 28,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Character name field with validation
                  TextFormField(
                    controller: nameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: "Character Name",
                      labelStyle: const TextStyle(color: Colors.white70),
                      filled: true,
                      fillColor: Colors.white10,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Name cannot be empty";
                      }
                      if (value.trim().length < 3) {
                        return "Name must be at least 3 characters long";
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    "Traits",
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  const SizedBox(height: 10),

                  // 🔹 Dotted trait chips
                  ValueListenableBuilder<List<String>>(
                    valueListenable: selectedTraits,
                    builder: (context, selected, _) {
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: allTraits.map((trait) {
                          final isSelected = selected.contains(trait);

                          return GestureDetector(
                            onTap: () {
                              if (isSelected) {
                                selectedTraits.value = selected
                                    .where((t) => t != trait)
                                    .toList();
                              } else {
                                selectedTraits.value = [...selected, trait];
                              }
                            },
                            child: DottedBorder(
                              color: isSelected
                                  ? Colors.pinkAccent
                                  : Colors.grey,
                              strokeWidth: 1.5,
                              borderType: BorderType.RRect,
                              radius: const Radius.circular(12),
                              dashPattern: const [6, 3],
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.pinkAccent.withOpacity(0.2)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  trait,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.pinkAccent
                                        : Colors.white70,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Save button with loading
                  ValueListenableBuilder<bool>(
                    valueListenable: isLoading,
                    builder: (context, loading, _) {
                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.pinkAccent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: loading
                              ? null
                              : () async {
                                  if (_formKey.currentState?.validate() ??
                                      false) {
                                    String newName = nameController.text.trim();
                                    List<String> newTraits =
                                        selectedTraits.value;

                                    isLoading.value = true; // start loading

                                    final status =
                                        await _CharacterApi.updateCharacter(
                                          character.id,
                                          newName,
                                          newTraits,
                                        );

                                    isLoading.value = false; // stop loading

                                    if (status == 200) {
                                      this.onUpdated();
                                      Navigator.pop(modalContext);
                                      ScaffoldMessenger.of(
                                        context, // Use the original context for SnackBar
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            "Character updated successfully!",
                                          ),
                                          backgroundColor: Colors.green,
                                          duration: Duration(seconds: 2),
                                        ),
                                      );
                                    } else if (status == 402) {
                                      // Store the original context before closing modal
                                      final originalContext = context;

                                      // Close the modal first
                                      Navigator.pop(modalContext);

                                      // Use Future.delayed to ensure modal is fully closed
                                      Future.delayed(
                                        const Duration(milliseconds: 100),
                                        () {
                                          _showCreditPopup(originalContext);
                                        },
                                      );
                                    } else {
                                      ScaffoldMessenger.of(
                                        context, // Use original context for SnackBar
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            "Update failed. Please try again.",
                                          ),
                                          backgroundColor: Colors.red,
                                          duration: Duration(seconds: 2),
                                        ),
                                      );
                                    }
                                  }
                                },
                          child: loading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  "Save",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

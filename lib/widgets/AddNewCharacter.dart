// widgets/add_new_character_button.dart
import 'package:ai_girlfriend/widgets/ComingSoonModal.dart';
import 'package:flutter/material.dart';

class AddNewCharacterButton extends StatelessWidget {
  const AddNewCharacterButton({super.key});

  void _showComingSoonModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return const ComingSoonModal();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 16),
      child: GestureDetector(
        onTap: () => _showComingSoonModal(context),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF424242), Color(0xFF616161)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const CircleAvatar(
                radius: 40,
                backgroundColor: Colors.transparent,
                child: Icon(Icons.add, size: 30, color: Colors.white),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add New',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

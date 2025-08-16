import 'package:flutter/material.dart';

typedef OnNavItemSelected = void Function(int index);

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final OnNavItemSelected onItemSelected;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      backgroundColor: Colors.grey.shade900,
      selectedItemColor: Colors.pinkAccent,
      unselectedItemColor: Colors.white70,
      currentIndex: currentIndex,
      onTap: onItemSelected,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
      ],
    );
  }
}

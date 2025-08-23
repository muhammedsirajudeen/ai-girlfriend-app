// home_screen.dart
import 'dart:io';
import 'dart:math';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/api/CharacterApi.dart';
import 'package:ai_girlfriend/main.dart';
import 'package:ai_girlfriend/widgets/HomePageWidgets.dart';
import 'package:ai_girlfriend/widgets/UtilityWidgets.dart';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/components/CustomNavbar.dart';
import 'package:ai_girlfriend/screens/ChatScreen.dart';
import 'package:ai_girlfriend/screens/ProfileScreen.dart';

// Import the new widget files
// import 'widgets/home_page_widget.dart';
// import 'widgets/exit_confirmation_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final _CharacterApi = CharacterApi();
  List<Character> _characters = [];

  Future<void> getCharacters() async {
    final characters = await _CharacterApi.getCharacters();
    if (characters != null) {
      final random = Random();
      setState(() {
        _characters = characters.map((character) {
          return Character(
            characterName: character.characterName,
            characterPhoto: character.characterPhoto,
            isOnline: random.nextBool(),
            hasNewMessage: random.nextDouble() < 0.3,
            id: character.id,
            userId: '',
            tags: character.tags,
          );
        }).toList();
      });
    }
  }

  // Pages for bottom navigation
  List<Widget> get _pages => [
    HomePageWidget(characters: _characters, onUpdated: getCharacters),
    const ProfileScreen(),
  ];
  @override
  void initState() {
    super.initState();
    getCharacters();
  }

  Future<bool> _onWillPop() async {
    return await showDialog(
          context: context,
          builder: (context) => const ExitConfirmationDialog(),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0A),
        body: _pages[_currentIndex],
        bottomNavigationBar: CustomBottomNavBar(
          currentIndex: _currentIndex,
          onItemSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
        ),
      ),
    );
  }
}

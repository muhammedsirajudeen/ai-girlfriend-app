// home_screen.dart
import 'dart:math';
import 'package:ai_girlfriend/api/CharacterApi.dart';
import 'package:ai_girlfriend/widgets/HomePageWidgets.dart';
import 'package:ai_girlfriend/widgets/TutorialModal.dart';
import 'package:ai_girlfriend/widgets/UtilityWidgets.dart';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/components/CustomNavbar.dart';
import 'package:ai_girlfriend/screens/ForceUpdateScreen.dart';
import 'package:ai_girlfriend/screens/ProfileScreen.dart';
import 'package:ai_girlfriend/services/AppUpdateService.dart';
import 'package:ai_girlfriend/services/CreditService.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final _CharacterApi = CharacterApi();
  List<Character> _characters = [];
  bool _showTutorial = false;
  bool _tutorialChecked = false;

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

  Future<void> _checkTutorial() async {
    final shouldShow = await TutorialService.shouldShowTutorial();
    setState(() {
      _showTutorial = shouldShow;
      _tutorialChecked = true;
    });
  }

  void _onTutorialComplete() {
    setState(() {
      _showTutorial = false;
    });
  }

  // Pages for bottom navigation
  List<Widget> get _pages => [
    HomePageWidget(
      characters: _characters,
      onUpdated: getCharacters,
      onProfileTap: () => setState(() => _currentIndex = 1),
    ),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    getCharacters();
    _checkTutorial();
    _checkAppUpdate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAppUpdate();
      CreditService.instance.handleAppResumed();
    }
  }

  Future<void> _checkAppUpdate() async {
    final updateRequired = await AppUpdateService.instance.checkForImmediateUpdate();
    if (updateRequired && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const ForceUpdateScreen()),
        (route) => false,
      );
    }
  }

  Future<bool> _onWillPop() async {
    // If tutorial is showing and not on last page, prevent back
    if (_showTutorial) {
      return false;
    }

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
        body: Stack(
          children: [
            // Main app content
            _pages[_currentIndex],

            // Tutorial overlay
            if (_tutorialChecked && _showTutorial)
              TutorialModal(onComplete: _onTutorialComplete),
          ],
        ),
        bottomNavigationBar: _showTutorial
            ? null // Hide bottom nav when tutorial is showing
            : CustomBottomNavBar(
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

// Extension method to easily reset tutorial for testing purposes
extension TutorialDebug on _HomeScreenState {
  void resetTutorialForTesting() async {
    await TutorialService.resetTutorial();
    _checkTutorial();
  }
}

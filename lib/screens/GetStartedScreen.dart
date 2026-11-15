import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/screens/ForceUpdateScreen.dart';
import 'package:ai_girlfriend/screens/HomeScreen.dart';
import 'package:ai_girlfriend/screens/LoginScreen.dart';
import 'package:ai_girlfriend/services/AppUpdateService.dart';
import 'package:ai_girlfriend/services/ShorebirdService.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GetStartedScreen extends StatefulWidget {
  const GetStartedScreen({super.key});

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen>
    with TickerProviderStateMixin {
  bool _isInitializing = true;
  bool _animationsInitialized = false;

  late AnimationController _fadeController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _pulseAnimation;

  final _registrationApi = RegistrationApis();

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _checkFirstLaunchAndToken();
    ShorebirdService.instance.checkForAndDownloadPatch();

    // Pre-cache images safely after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _precacheHomeImages();
    });
  }

  void _setupAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _pulseAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _pulseController.repeat(reverse: true);
    _animationsInitialized = true;
  }

  Future<void> _precacheHomeImages() async {
    final List<String> urls = [
      "https://muhammedsirajudeen.github.io/static-assets/Maya.jpg",
      "https://muhammedsirajudeen.github.io/static-assets/Keerthi.jpg",
      "https://muhammedsirajudeen.github.io/static-assets/Anjali.jpg",
    ];

    for (var url in urls) {
      precacheImage(NetworkImage(url), context);
    }
  }

  Future<void> _checkFirstLaunchAndToken() async {
    // Check for mandatory in-app update before proceeding
    final isUpdateRequired = await AppUpdateService.instance.checkForImmediateUpdate();
    if (isUpdateRequired && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ForceUpdateScreen()),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final seenGetStarted = prefs.getBool("seenGetStarted") ?? false;

    if (!seenGetStarted) {
      await prefs.setBool("seenGetStarted", true);
      _verifyToken();
    } else {
      _verifyToken(skipUI: true);
    }
  }

  Future<void> _verifyToken({bool skipUI = false}) async {
    if (mounted && !skipUI) setState(() => _isInitializing = true);
    try {
      await Future.delayed(const Duration(milliseconds: 500));
      final user = await _registrationApi.verifyProfile();

      if (mounted) {
        if (user != null) {
          _navigateToHome();
        } else {
          if (skipUI) {
            _navigateToLogin();
          } else {
            _showGetStarted();
          }
        }
      }
    } catch (e) {
      if (mounted) {
        if (skipUI) {
          _navigateToLogin();
        } else {
          _showGetStarted();
        }
      }
    }
  }

  void _navigateToHome() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomeScreen()),
      );
    });
  }

  void _navigateToLogin() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    });
  }

  void _showGetStarted() {
    if (mounted) {
      setState(() => _isInitializing = false);
      if (_animationsInitialized) _fadeController.forward();
    }
  }

  Widget _buildLoadingScreen() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Background image
        Image.asset("assets/get_started.png", fit: BoxFit.cover),
        // Dark overlay for contrast
        Container(color: Colors.black.withOpacity(0.5)),
        // Center content
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Pulsing heart
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _pulseAnimation.value,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withOpacity(0.4),
                            Colors.white.withOpacity(0.05),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.pinkAccent.withOpacity(0.4),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.favorite,
                        size: 70,
                        color: Colors.pinkAccent,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 30),
              const Text(
                "Preparing your experience...",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1.2,
                  shadows: [
                    Shadow(
                      color: Colors.black45,
                      offset: Offset(0, 2),
                      blurRadius: 4,
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 220,
                child: LinearProgressIndicator(
                  backgroundColor: Colors.white.withOpacity(0.2),
                  valueColor: const AlwaysStoppedAnimation(Colors.pinkAccent),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Verifying your account 💖",
                style: TextStyle(fontSize: 16, color: Colors.white70),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGetStartedContent() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset("assets/get_started.png", fit: BoxFit.cover),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withOpacity(0.4),
                  Colors.black.withOpacity(0.7),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 60,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Arikil oral",
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Chat in Manglish with your virtual girlfriend. Always there for you, anytime.",
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _navigateToLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pinkAccent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        "Get Started",
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: _navigateToLogin,
                    child: const Text(
                      "Already have an account? Login",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isInitializing ? _buildLoadingScreen() : _buildGetStartedContent(),
    );
  }
}

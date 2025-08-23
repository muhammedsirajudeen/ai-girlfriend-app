import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/screens/HomeScreen.dart';
import 'package:ai_girlfriend/screens/RegisterScreen.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isInitializing = true;
  final _RegistrationApi = RegistrationApis();

  // Animation controllers for loading UI
  late AnimationController _fadeController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _pulseAnimation;

  // Add this flag to track animation initialization
  bool _animationsInitialized = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _checkLoggedIn();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Safe place for precacheImage
    precacheImage(
      NetworkImage(
        "https://muhammedsirajudeen.github.io/static-assets/Maya.jpg",
      ),
      context,
    );
    precacheImage(
      NetworkImage(
        "https://muhammedsirajudeen.github.io/static-assets/Keerthi.jpg",
      ),
      context,
    );
    precacheImage(
      NetworkImage(
        "https://muhammedsirajudeen.github.io/static-assets/Anjali.jpg",
      ),
      context,
    );
  }

  void _setupAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _pulseController.repeat(reverse: true);

    // Mark animations as initialized
    setState(() {
      _animationsInitialized = true;
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _pulseController.dispose();
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Enhanced token validation with proper error handling
  Future<void> _checkLoggedIn() async {
    try {
      setState(() => _isInitializing = true);

      // Add a small delay for smooth UI transition
      await Future.delayed(const Duration(milliseconds: 500));

      final user = await _RegistrationApi.verifyProfile();
      print("Token verification result: $user");

      if (mounted) {
        if (user != null) {
          // Token is valid, navigate to home
          _navigateToHome();
        } else {
          // Token is invalid or doesn't exist, show login form
          _showLoginForm();
        }
      }
    } catch (e) {
      print("Error during token verification: $e");
      // On any error, show login form
      if (mounted) {
        _showLoginForm();
        _showErrorSnackBar("Connection error. Please try again.");
      }
    }
  }

  void _navigateToHome() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreen(),
            settings: const RouteSettings(name: '/home'),
          ),
        );
      }
    });
  }

  void _showLoginForm() {
    setState(() => _isInitializing = false);
    if (_animationsInitialized) {
      _fadeController.forward();
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        final name = _nameController.text.trim();
        final password = _passwordController.text.trim();
        final status = await _RegistrationApi.loginUser(name, password);

        if (mounted) {
          setState(() => _isLoading = false);

          if (status == 200) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("സ്വാഗതം $name ❤️"),
                backgroundColor: Colors.green.shade700,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => HomeScreen()),
            );
          } else if (status == 404) {
            _showErrorSnackBar("Please signup! 😢");
          } else {
            _showErrorSnackBar("പാസ്‌വേഡ് തെറ്റ്! 😢");
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showErrorSnackBar("Login failed. Please try again.");
          print("Login error: $e");
        }
      }
    }
  }

  void _handleRegister() {
    if (_isLoading) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RegisterScreen()),
    );
  }

  Widget _buildLoadingScreen() {
    // Return a simple loading screen if animations aren't ready
    if (!_animationsInitialized) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          ),
        ),
        child: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withOpacity(0.3),
                          Colors.white.withOpacity(0.1),
                        ],
                      ),
                    ),
                    child: const Icon(
                      Icons.favorite,
                      size: 60,
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 30),
            const Text(
              "പരിശോധിക്കുന്നു...",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: 200,
              child: LinearProgressIndicator(
                backgroundColor: Colors.white.withOpacity(0.3),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "നിന്റെ അക്കൗണ്ട് വെരിഫൈ ചെയ്യുന്നു 💖",
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.8),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    // Return a simple form if animations aren't ready
    if (!_animationsInitialized) {
      return _buildStaticLoginForm();
    }

    return FadeTransition(
      opacity: _fadeAnimation,
      child: _buildLoginFormContent(),
    );
  }

  Widget _buildStaticLoginForm() {
    return _buildLoginFormContent();
  }

  Widget _buildLoginFormContent() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset("assets/hero.png", fit: BoxFit.cover),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.3),
                Colors.black.withOpacity(0.6),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "സ്വാഗതം ❤️",
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        offset: Offset(2, 2),
                        blurRadius: 6,
                        color: Colors.black54,
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  "നിന്റെ പ്രിയതമയോട് സംസാരിക്കാൻ,\nലോഗിൻ ചെയ്യൂ 💕",
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white70,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                // Username input
                TextFormField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Enter your name",
                    hintStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: Colors.black45,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.person, color: Colors.white70),
                    errorStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? "പേര് നൽകണം!" : null,
                ),
                const SizedBox(height: 20),
                // Password input
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Enter your password",
                    hintStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: Colors.black45,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.lock, color: Colors.white70),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: Colors.white70,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    errorStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty)
                      return "പാസ്‌വേഡ് നൽകണം!";
                    if (value.length < 4) return "പാസ്‌വേഡ് കുറവ് ആണ്!";
                    return null;
                  },
                ),
                const SizedBox(height: 30),
                // Login button
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 80,
                      vertical: 16,
                    ),
                    elevation: _isLoading ? 0 : 8,
                    shadowColor: Colors.black26,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.black,
                            ),
                          ),
                        )
                      : const Text(
                          "Login 💖",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                ),
                const SizedBox(height: 15),
                // Register button
                OutlinedButton(
                  onPressed: _isLoading ? null : _handleRegister,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white, width: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 70,
                      vertical: 16,
                    ),
                  ),
                  child: const Text(
                    "Register ✨",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isInitializing ? _buildLoadingScreen() : _buildLoginForm(),
    );
  }
}

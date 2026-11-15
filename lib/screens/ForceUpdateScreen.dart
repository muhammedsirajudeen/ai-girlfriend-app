import 'package:ai_girlfriend/services/AppUpdateService.dart';
import 'package:flutter/material.dart';

/// Screen displayed when an immediate / forceful update is required by Google Play.
/// Non-dismissible: user must update to continue using Arikil.
class ForceUpdateScreen extends StatefulWidget {
  const ForceUpdateScreen({super.key});

  @override
  State<ForceUpdateScreen> createState() => _ForceUpdateScreenState();
}

class _ForceUpdateScreenState extends State<ForceUpdateScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _isUpdating = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Automatically trigger Google Play update on first screen appearance
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _triggerUpdate();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _triggerUpdate() async {
    if (_isUpdating) return;
    setState(() {
      _isUpdating = true;
      _statusMessage = "Launching Google Play update...";
    });

    try {
      final result = await AppUpdateService.instance.performImmediateUpdate();
      if (!mounted) return;

      if (result != null) {
        setState(() {
          _statusMessage = "Update in progress. Please complete the installation in Google Play.";
        });
      } else {
        setState(() {
          _statusMessage = "Please update via Google Play Store to continue.";
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = "Unable to start native update. Tap below to open Google Play Store.";
      });
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        // Prevent back button: update is mandatory
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0814),
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.3),
              radius: 1.2,
              colors: [
                Color(0xFF2C0B4D),
                Color(0xFF130623),
                Color(0xFF090212),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),

                  // Glowing Animated Icon Container
                  ScaleTransition(
                    scale: _pulseAnimation,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE91E63), Color(0xFF9C27B0)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFE91E63).withValues(alpha: 0.45),
                            blurRadius: 36,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.system_update_rounded,
                          color: Colors.white,
                          size: 64,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 36),

                  // Pill Tag
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE91E63).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFE91E63).withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Text(
                      "MANDATORY UPDATE",
                      style: TextStyle(
                        color: Color(0xFFFF4081),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Title
                  const Text(
                    "Update Required",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 12),

                  // Subtitle Description
                  Text(
                    "A new version of Arikil is available with critical improvements. To keep chatting with your Malayalam AI friend, please update your app now.",
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 14,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  if (_statusMessage != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Text(
                        _statusMessage!,
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],

                  const Spacer(),

                  // Update Now Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      icon: _isUpdating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.download_rounded, color: Colors.white),
                      label: const Text(
                        "Update Now",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE91E63),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                        elevation: 6,
                        shadowColor: const Color(0xFFE91E63).withValues(alpha: 0.5),
                      ),
                      onPressed: _isUpdating ? null : _triggerUpdate,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Open Google Play directly fallback
                  TextButton.icon(
                    icon: const Icon(Icons.open_in_new, size: 14, color: Colors.white54),
                    label: const Text(
                      "Open in Google Play Store",
                      style: TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                    onPressed: () => AppUpdateService.instance.openPlayStore(),
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

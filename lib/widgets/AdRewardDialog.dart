import 'dart:async';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:flutter/material.dart';

class AdRewardDialog extends StatefulWidget {
  final Function(double newBalance)? onRewardEarned;

  const AdRewardDialog({super.key, this.onRewardEarned});

  /// Static helper to quickly show the ad dialog from any screen
  static Future<void> show(BuildContext context, {Function(double newBalance)? onRewardEarned}) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AdRewardDialog(onRewardEarned: onRewardEarned),
    );
  }

  @override
  State<AdRewardDialog> createState() => _AdRewardDialogState();
}

class _AdRewardDialogState extends State<AdRewardDialog> with SingleTickerProviderStateMixin {
  final _registrationApi = RegistrationApis();

  int _countdown = 5;
  Timer? _timer;
  bool _adCompleted = false;
  bool _isClaiming = false;
  int _sessionAdsWatched = 0;
  double _sessionCreditsEarned = 0.0;
  double? _latestBalance;
  String? _errorMessage;

  // Sponsor themes to vary the ads
  final List<Map<String, dynamic>> _sampleAds = [
    {
      "title": "Arikil AI Premium",
      "subtitle": "Unlock unlimited fast chats and exclusive personalities!",
      "icon": Icons.favorite,
      "tag": "Featured Partner",
      "color": Color(0xFFE91E63),
    },
    {
      "title": "Smart Chat Pro",
      "subtitle": "Advanced AI conversation with natural local voice tones.",
      "icon": Icons.auto_awesome,
      "tag": "Sponsored App",
      "color": Color(0xFF9C27B0),
    },
    {
      "title": "Kerala Connect",
      "subtitle": "Discover the most vibrant communities and cultural events.",
      "icon": Icons.explore,
      "tag": "Trending Now",
      "color": Color(0xFF00BCD4),
    },
  ];

  int _adIndex = 0;

  @override
  void initState() {
    super.initState();
    _startAd();
  }

  void _startAd() {
    _timer?.cancel();
    setState(() {
      _countdown = 5;
      _adCompleted = false;
      _isClaiming = false;
      _errorMessage = null;
      _adIndex = _sessionAdsWatched % _sampleAds.length;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown > 1) {
        setState(() {
          _countdown--;
        });
      } else {
        timer.cancel();
        _onAdFinished();
      }
    });
  }

  Future<void> _onAdFinished() async {
    setState(() {
      _countdown = 0;
      _isClaiming = true;
    });

    final result = await _registrationApi.claimAdReward();

    if (!mounted) return;

    if (result != null) {
      final double newBalance = result['creditBalance'] as double;
      final double earned = result['creditsEarned'] as double;

      setState(() {
        _isClaiming = false;
        _adCompleted = true;
        _sessionAdsWatched++;
        _sessionCreditsEarned += earned;
        _latestBalance = newBalance;
      });

      widget.onRewardEarned?.call(newBalance);
    } else {
      setState(() {
        _isClaiming = false;
        _errorMessage = "Failed to claim reward. Please check your internet connection.";
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _handleClose() {
    if (!_adCompleted && _countdown > 0) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            "Skip Ad?",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: const Text(
            "If you close the ad early, you will not receive your +2.00 free credits.",
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx); // Close confirmation
                Navigator.pop(context); // Close ad dialog
              },
              child: const Text("Exit Anyway", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE91E63),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Resume Watching", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentAd = _sampleAds[_adIndex];
    final progress = (5 - _countdown) / 5.0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.pinkAccent.withValues(alpha: 0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.pinkAccent.withValues(alpha: 0.2),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF1F1F1F),
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: (currentAd["color"] as Color).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: currentAd["color"] as Color, width: 0.8),
                      ),
                      child: Text(
                        currentAd["tag"] as String,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: currentAd["color"] as Color,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Countdown badge or Completed badge
                      if (!_adCompleted)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.timer_outlined, size: 14, color: Colors.white70),
                              const SizedBox(width: 4),
                              Text(
                                _isClaiming ? "Granting..." : "Reward in ${_countdown}s",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.shade800,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle, size: 14, color: Colors.white),
                              SizedBox(width: 4),
                              Text(
                                "+2 Earned",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                        onPressed: _handleClose,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Progress Bar
            ClipRRect(
              child: LinearProgressIndicator(
                value: _adCompleted ? 1.0 : progress,
                backgroundColor: const Color(0xFF2C2C2C),
                valueColor: AlwaysStoppedAnimation(
                  _adCompleted ? Colors.greenAccent : const Color(0xFFE91E63),
                ),
                minHeight: 4,
              ),
            ),

            // Ad Visual Stage
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  // Animated Ad Showcase Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          (currentAd["color"] as Color).withValues(alpha: 0.2),
                          const Color(0xFF1E1E1E),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: (currentAd["color"] as Color).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          currentAd["icon"] as IconData,
                          size: 56,
                          color: currentAd["color"] as Color,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          currentAd["title"] as String,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          currentAd["subtitle"] as String,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Status / Reward Display
                  if (_isClaiming) ...[
                    const CircularProgressIndicator(color: Color(0xFFE91E63), strokeWidth: 2.5),
                    const SizedBox(height: 12),
                    const Text(
                      "Adding +2.00 credits to your account...",
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ] else if (_adCompleted) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade900.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade700, width: 1),
                      ),
                      child: Column(
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "🎉 Reward Added: ",
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                "+2.00 Credits",
                                style: TextStyle(
                                  color: Colors.greenAccent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          if (_latestBalance != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              "New Balance: ${_latestBalance!.toStringAsFixed(2)} Credits",
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ] else if (_errorMessage != null) ...[
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ] else ...[
                    Text(
                      "Watch this 5-second ad to gain +2.00 free credits!",
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ],

                  if (_sessionAdsWatched > 0) ...[
                    const SizedBox(height: 12),
                    Text(
                      "Session: $_sessionAdsWatched ad(s) watched (+${_sessionCreditsEarned.toStringAsFixed(0)} credits earned)",
                      style: const TextStyle(color: Color(0xFF9E9E9E), fontSize: 12),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Actions
                  if (_adCompleted) ...[
                    // Button to watch another ad consecutively (user wants 5, 10, 20 ads)
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.play_circle_filled, color: Colors.white),
                        label: const Text(
                          "Watch Another Ad (+2 Credits)",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE91E63),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        onPressed: _startAd,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF444444)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Done / Continue",
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ),
                    ),
                  ] else ...[
                    Text(
                      "Please wait until the timer finishes to claim your reward",
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

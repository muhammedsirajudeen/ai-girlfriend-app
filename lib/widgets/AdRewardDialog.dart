import 'dart:async';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/services/AdMobService.dart';
import 'package:flutter/foundation.dart';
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

  bool _adCompleted = false;
  bool _isClaiming = false;
  bool _isLoadingGoogleAd = false;
  int _sessionAdsWatched = 0;
  double _sessionCreditsEarned = 0.0;
  double? _latestBalance;
  String? _errorMessage;

  // Sponsor themes to vary the preview card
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
    _adIndex = _sessionAdsWatched % _sampleAds.length;
    // Preload Google AdMob Rewarded Ad in the background without auto-playing
    AdMobService.instance.loadRewardedAd();
  }

  /// Triggered ONLY when user explicitly taps "Watch Google Video Ad"
  void _watchGoogleAd() {
    if (_isLoadingGoogleAd || _isClaiming) return;

    setState(() {
      _isLoadingGoogleAd = true;
      _errorMessage = null;
    });

    AdMobService.instance.showRewardedAd(
      onUserEarnedReward: (reward) async {
        if (!mounted) return;
        setState(() {
          _isLoadingGoogleAd = false;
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
            _adIndex = _sessionAdsWatched % _sampleAds.length;
          });

          widget.onRewardEarned?.call(newBalance);
        } else {
          setState(() {
            _isClaiming = false;
            _errorMessage = "Failed to sync reward with server. Please try again.";
          });
        }
      },
      onAdClosed: () {
        if (mounted) {
          setState(() {
            _isLoadingGoogleAd = false;
          });
        }
      },
      onAdFailed: (error) {
        if (mounted) {
          setState(() {
            _isLoadingGoogleAd = false;
            _errorMessage = "Google Ad: $error\n(Tip: If using the new ad unit, AdMob may take up to an hour to start serving. Toggle to Sample Unit below to test immediately!)";
          });
        }
      },
    );
  }

  void _handleClose() {
    if (_isClaiming) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final currentAd = _sampleAds[_adIndex];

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
                      // Reward Status Badge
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
                              const Icon(Icons.diamond_outlined, size: 14, color: Colors.pinkAccent),
                              const SizedBox(width: 4),
                              Text(
                                _isClaiming ? "Granting..." : "Reward: +2 Credits",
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

            // Top Progress / Accent Bar
            ClipRRect(
              child: LinearProgressIndicator(
                value: _adCompleted ? 1.0 : (_isLoadingGoogleAd || _isClaiming ? null : 0.0),
                backgroundColor: const Color(0xFF2C2C2C),
                valueColor: AlwaysStoppedAnimation(
                  _adCompleted ? Colors.greenAccent : const Color(0xFFE91E63),
                ),
                minHeight: 4,
              ),
            ),

            // Main Stage
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  // Showcase Card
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
                  ] else if (_isLoadingGoogleAd) ...[
                    const CircularProgressIndicator(color: Color(0xFFE91E63), strokeWidth: 2.5),
                    const SizedBox(height: 12),
                    const Text(
                      "Preparing Google Video Ad...",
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
                    const Text(
                      "Tap below to watch a short video ad and earn +2.00 free credits!",
                      style: TextStyle(color: Colors.white, fontSize: 13),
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

                  // Primary Ad Action
                  if (!_isLoadingGoogleAd && !_isClaiming) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.play_circle_filled, color: Colors.white),
                        label: Text(
                          _adCompleted
                              ? "Watch Another Ad (+2 Credits)"
                              : "Watch Google Video Ad (+2 Credits)",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE91E63),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        onPressed: _watchGoogleAd,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_adCompleted) ...[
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
                    ],
                  ],

                  // Mode Toggle for Sample / Live Ad Unit (only visible in debug mode)
                  if (kDebugMode) _buildAdMobModeToggle(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdMobModeToggle() {
    if (!kDebugMode) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.ad_units,
                      size: 14,
                      color: AdMobService.useSampleAds ? Colors.amberAccent : Colors.pinkAccent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AdMobService.useSampleAds ? "AdMob: Sample Unit" : "AdMob: Live Unit",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  AdMobService.useSampleAds
                      ? "Recommended while new unit propagates (~1h)"
                      : "ID: ca-app-pub-.../6898262366",
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Switch(
            value: AdMobService.useSampleAds,
            activeThumbColor: const Color(0xFFE91E63),
            onChanged: (val) {
              setState(() {
                AdMobService.useSampleAds = val;
              });
              AdMobService.instance.loadRewardedAd();
            },
          ),
        ],
      ),
    );
  }
}

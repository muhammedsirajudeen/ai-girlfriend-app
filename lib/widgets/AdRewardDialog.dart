import 'dart:async';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/constants/ui_constants.dart';
import 'package:ai_girlfriend/services/AdMobService.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AdRewardDialog extends StatefulWidget {
  final Function(double newBalance)? onRewardEarned;

  const AdRewardDialog({super.key, this.onRewardEarned});

  /// Static helper to quickly show the ad reward sheet from any screen
  static Future<void> show(
    BuildContext context, {
    Function(double newBalance)? onRewardEarned,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => AdRewardDialog(onRewardEarned: onRewardEarned),
    );
  }

  @override
  State<AdRewardDialog> createState() => _AdRewardDialogState();
}

class _AdRewardDialogState extends State<AdRewardDialog>
    with SingleTickerProviderStateMixin {
  final _registrationApi = RegistrationApis();

  bool _adCompleted = false;
  bool _isClaiming = false;
  bool _isLoadingGoogleAd = false;
  int _sessionAdsWatched = 0;
  double _sessionCreditsEarned = 0.0;
  double? _latestBalance;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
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
          });

          widget.onRewardEarned?.call(newBalance);
        } else {
          setState(() {
            _isClaiming = false;
            _errorMessage =
                "Failed to sync reward with server. Please try again.";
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
            _errorMessage = "The video could not be loaded. Please try again.";
            debugPrint("Rewarded ad failed: $error");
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
    final busy = _isLoadingGoogleAd || _isClaiming;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(UIConstants.radiusXLarge),
        ),
        border: Border.all(
          color: UIConstants.primaryGradientStart.withValues(alpha: 0.3),
          width: 1.2,
        ),
        boxShadow: UIConstants.cardShadow,
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: 'Close',
                        onPressed: busy ? null : _handleClose,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white54,
                          size: 21,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: UIConstants.primaryGradientStart.withValues(
                        alpha: 0.12,
                      ),
                      border: Border.all(
                        color: UIConstants.primaryGradientStart.withValues(
                          alpha: 0.28,
                        ),
                      ),
                    ),
                    child: Icon(
                      _adCompleted
                          ? Icons.check_rounded
                          : Icons.play_arrow_rounded,
                      color: UIConstants.primaryGradientStart,
                      size: 38,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    _adCompleted
                        ? 'Credits added'
                        : 'A little something for you',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _adCompleted
                        ? 'Your balance is now ${_latestBalance?.toStringAsFixed(2) ?? '—'} credits.'
                        : 'Watch a short video and enjoy a reward.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 18,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: UIConstants.primaryGradientStart.withValues(
                          alpha: 0.18,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.diamond_outlined,
                          color: UIConstants.primaryGradientStart,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _adCompleted ? 'Reward received' : '+0.5 credits',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (busy) ...[
                    const SizedBox(height: 20),
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: UIConstants.primaryGradientStart,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _isClaiming
                          ? 'Adding your reward…'
                          : 'Preparing your video…',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                      ),
                    ),
                  ] else if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFF9A9A),
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: busy
                          ? null
                          : (_adCompleted ? _handleClose : _watchGoogleAd),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: UIConstants.primaryGradientStart,
                        disabledBackgroundColor: UIConstants
                            .primaryGradientStart
                            .withValues(alpha: 0.5),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        _adCompleted
                            ? 'Done'
                            : _errorMessage != null
                            ? 'Try again'
                            : 'Watch video',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (kDebugMode) _buildAdMobModeToggle(),
                ],
              ),
            ),
          ),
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
                      color: AdMobService.useSampleAds
                          ? Colors.amberAccent
                          : Colors.pinkAccent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AdMobService.useSampleAds
                          ? "AdMob: Sample Unit"
                          : "AdMob: Live Unit",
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

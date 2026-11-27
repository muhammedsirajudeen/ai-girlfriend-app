import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/services/CreditService.dart';

/// Google Mobile Ads (AdMob) Service for Arikil | Malayalam AI Friend
/// Handles SDK initialization, preloading, and showing Rewarded Ads for free user credits.
class AdMobService {
  AdMobService._();
  static final AdMobService instance = AdMobService._();

  // App ID: Arikil | Malayalam AI Friend
  static const String appId = "ca-app-pub-3047817166053977~2286044029";

  // Production Rewarded Ad Unit ID: "ad for credits"
  static const String productionRewardedAdUnitId = "ca-app-pub-3047817166053977/6898262366";

  // Google Official Sample Rewarded Ad Unit IDs (for safe testing while new ad unit propagates)
  static const String sampleRewardedAdUnitIdAndroid = "ca-app-pub-3940256099942544/5224354917";
  static const String sampleRewardedAdUnitIdIOS = "ca-app-pub-3940256099942544/1712485313";

  /// Flag to switch between Google Sample Ads and Live Production Ads.
  /// New AdMob ad units take up to an hour to start serving ads.
  /// Default: true in debug mode to comply with AdMob policy (preventing self-impressions).
  static bool useSampleAds = kDebugMode;

  final RegistrationApis _api = RegistrationApis();

  RewardedAd? _rewardedAd;
  bool _isLoading = false;
  int _loadAttempts = 0;
  static const int _maxRetries = 3;
  String? _lastError;

  bool get isLoaded => _rewardedAd != null;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  /// Returns the appropriate Rewarded Ad Unit ID based on platform and sample/production configuration.
  static String get rewardedAdUnitId {
    if (useSampleAds) {
      if (!kIsWeb && Platform.isIOS) {
        return sampleRewardedAdUnitIdIOS;
      }
      return sampleRewardedAdUnitIdAndroid;
    }
    return productionRewardedAdUnitId;
  }

  /// Initialize the Google Mobile Ads SDK safely.
  /// Handles non-mobile platforms (e.g. desktop/web/tests) gracefully without throwing.
  static Future<void> initialize() async {
    if (kIsWeb) return;
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        await MobileAds.instance.initialize();
        debugPrint("✅ Google Mobile Ads SDK initialized (App ID: $appId)");
        // Preload first rewarded ad in the background
        instance.loadRewardedAd();
      }
    } catch (e) {
      debugPrint("⚠️ Google Mobile Ads SDK initialization bypassed/failed: $e");
    }
  }

  /// Preload a Rewarded Ad
  void loadRewardedAd({VoidCallback? onAdLoaded, Function(LoadAdError)? onAdFailed}) {
    if (kIsWeb) {
      onAdFailed?.call(LoadAdError(0, "unsupported_platform", "Web not supported", null));
      return;
    }

    try {
      if (!Platform.isAndroid && !Platform.isIOS) {
        onAdFailed?.call(LoadAdError(0, "unsupported_platform", "Desktop not supported", null));
        return;
      }
    } catch (_) {
      // In test environments where Platform is unavailable
      return;
    }

    if (_rewardedAd != null) {
      onAdLoaded?.call();
      return;
    }

    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _lastError = null;
    final unitId = rewardedAdUnitId;
    debugPrint("🎬 Loading Rewarded Ad (Unit: $unitId, SampleMode: $useSampleAds)...");

    RewardedAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          debugPrint("✅ Rewarded ad successfully loaded: ${ad.responseInfo}");
          _rewardedAd = ad;
          _isLoading = false;
          _loadAttempts = 0;
          _lastError = null;
          _setAdCallbacks(ad);
          onAdLoaded?.call();
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint("❌ Rewarded ad failed to load (unit: $unitId): ${error.message} (code: ${error.code})");
          _rewardedAd = null;
          _isLoading = false;
          _loadAttempts++;
          _lastError = error.message;

          // If production ad failed (e.g. brand-new ad unit taking up to an hour to populate)
          // and we are in debug mode, fallback to sample ads automatically so testing continues.
          if (!useSampleAds && kDebugMode) {
            debugPrint("ℹ️ Falling back to Google sample ad unit for testing...");
            useSampleAds = true;
            loadRewardedAd(onAdLoaded: onAdLoaded, onAdFailed: onAdFailed);
            return;
          }

          if (_loadAttempts < _maxRetries) {
            Future.delayed(Duration(seconds: _loadAttempts * 2), () {
              loadRewardedAd();
            });
          }
          onAdFailed?.call(error);
        },
      ),
    );
  }

  void _setAdCallbacks(RewardedAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (RewardedAd ad) {
        debugPrint("🎬 Ad displayed full screen content.");
      },
      onAdDismissedFullScreenContent: (RewardedAd ad) {
        debugPrint("🎬 Ad dismissed by user.");
        ad.dispose();
        _rewardedAd = null;
        // Preload next ad
        loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (RewardedAd ad, AdError error) {
        debugPrint("❌ Ad failed to show: ${error.message}");
        ad.dispose();
        _rewardedAd = null;
        loadRewardedAd();
      },
    );
  }

  /// Show the loaded Rewarded Ad and claim reward upon completion.
  /// Complies with Google AdMob Rewarded Policy:
  /// - User explicitly opted in
  /// - Full reward granted on completion via backend API
  /// - User can dismiss early without receiving reward
  void showRewardedAd({
    required Function(RewardItem reward) onUserEarnedReward,
    VoidCallback? onAdClosed,
    Function(String error)? onAdFailed,
  }) {
    if (_rewardedAd == null) {
      debugPrint("⚠️ Rewarded ad not loaded. Loading now before showing...");
      loadRewardedAd(
        onAdLoaded: () {
          showRewardedAd(
            onUserEarnedReward: onUserEarnedReward,
            onAdClosed: onAdClosed,
            onAdFailed: onAdFailed,
          );
        },
        onAdFailed: (error) {
          onAdFailed?.call("Ad is loading or unavailable (${error.code}: ${error.message})");
        },
      );
      return;
    }

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (RewardedAd ad) {
        debugPrint("🎬 Rewarded Ad showing.");
      },
      onAdDismissedFullScreenContent: (RewardedAd ad) {
        debugPrint("🎬 Rewarded Ad closed.");
        ad.dispose();
        _rewardedAd = null;
        onAdClosed?.call();
        loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (RewardedAd ad, AdError error) {
        debugPrint("❌ Failed to show rewarded ad: ${error.message}");
        ad.dispose();
        _rewardedAd = null;
        onAdFailed?.call(error.message);
        loadRewardedAd();
      },
    );

    _rewardedAd!.show(
      onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
        debugPrint("🎉 AdMob reward earned: ${reward.amount} ${reward.type}");
        onUserEarnedReward(reward);
      },
    );
  }

  /// Convenience method: Shows rewarded ad, calls backend /user/reward-ad, and updates user credits.
  Future<void> showAndClaimReward({
    required BuildContext context,
    required Function(double newBalance, double earned) onSuccess,
    Function(String error)? onError,
  }) async {
    showRewardedAd(
      onUserEarnedReward: (reward) async {
        try {
          final result = await _api.claimAdReward();
          if (result != null) {
            final double newBalance = result['creditBalance'] as double;
            CreditService.instance.updateCredits(newBalance);
            final double earned = result['creditsEarned'] as double;
            onSuccess(newBalance, earned);
          } else {
            onError?.call("Failed to sync reward with server. Please try again.");
          }
        } catch (e) {
          onError?.call("Error claiming reward: $e");
        }
      },
      onAdFailed: (error) {
        onError?.call(error);
      },
    );
  }

  /// Dispose cached ad
  void dispose() {
    _rewardedAd?.dispose();
    _rewardedAd = null;
  }
}

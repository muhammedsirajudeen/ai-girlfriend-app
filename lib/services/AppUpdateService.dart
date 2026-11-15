import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';

/// Service responsible for managing Google Play In-App Updates,
/// specifically immediate / forceful updates where user must update before continuing.
class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  static const String packageName = "com.ciltriq.arikil";
  static const String playStoreMarketUrl = "market://details?id=$packageName";
  static const String playStoreWebUrl = "https://play.google.com/store/apps/details?id=$packageName";

  /// Testing flag for debug mode to preview the force update UI
  static bool forceUpdateForTesting = false;

  AppUpdateInfo? _updateInfo;
  bool _isUpdateRequired = false;
  bool _isChecking = false;

  AppUpdateInfo? get updateInfo => _updateInfo;
  bool get isUpdateRequired => _isUpdateRequired || (kDebugMode && forceUpdateForTesting);
  bool get isChecking => _isChecking;

  /// Checks Google Play for an update.
  /// Returns `true` if a forceful update is required/available.
  Future<bool> checkForImmediateUpdate() async {
    if (kIsWeb) return false;

    if (kDebugMode && forceUpdateForTesting) {
      _isUpdateRequired = true;
      return true;
    }

    try {
      if (!Platform.isAndroid) return false;
    } catch (_) {
      return false; // Platform check in non-standard/test environment
    }

    if (_isChecking) return _isUpdateRequired;
    _isChecking = true;

    try {
      debugPrint("🔍 Checking Google Play for in-app updates...");
      final info = await InAppUpdate.checkForUpdate();
      _updateInfo = info;

      debugPrint("📱 Update availability: ${info.updateAvailability}, immediateAllowed: ${info.immediateUpdateAllowed}");

      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        _isUpdateRequired = true;
        _isChecking = false;
        return true;
      } else {
        _isUpdateRequired = false;
      }
    } catch (e) {
      debugPrint("⚠️ In-app update check error (expected in debug or non-Play Store install): $e");
    } finally {
      _isChecking = false;
    }

    return _isUpdateRequired;
  }

  /// Initiates Google Play's native immediate full-screen update.
  /// If the user cancels or the native flow is unavailable, falls back to Google Play Store.
  Future<AppUpdateResult?> performImmediateUpdate() async {
    if (kIsWeb) return null;

    try {
      if (Platform.isAndroid) {
        debugPrint("🚀 Triggering Google Play Immediate In-App Update...");
        final result = await InAppUpdate.performImmediateUpdate();
        debugPrint("📥 Immediate update result: $result");
        return result;
      }
    } catch (e) {
      debugPrint("❌ Failed to perform immediate update via Play Core: $e. Falling back to Play Store.");
      await openPlayStore();
    }
    return null;
  }

  /// Opens the app listing directly in Google Play Store app or web browser
  Future<bool> openPlayStore() async {
    try {
      final marketUri = Uri.parse(playStoreMarketUrl);
      if (await canLaunchUrl(marketUri)) {
        return await launchUrl(marketUri, mode: LaunchMode.externalApplication);
      }

      final webUri = Uri.parse(playStoreWebUrl);
      if (await canLaunchUrl(webUri)) {
        return await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("❌ Error opening Play Store URL: $e");
    }
    return false;
  }
}

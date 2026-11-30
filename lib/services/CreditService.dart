import 'dart:async';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/services/StorageService.dart';

/// Centralized service to manage user credit balance and auto-refresh credits
/// whenever the user completes Google Play purchases or returns to the app.
class CreditService with WidgetsBindingObserver {
  static final CreditService _instance = CreditService._internal();
  static CreditService get instance => _instance;

  final ValueNotifier<double> creditsNotifier = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> paymentProcessingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isRefreshingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<int?> expiryDaysNotifier = ValueNotifier<int?>(null);
  final ValueNotifier<double?> expiringCreditsNotifier = ValueNotifier<double?>(null);
  final ValueNotifier<List<CreditBatchExpiry>> expiringBatchesNotifier =
      ValueNotifier<List<CreditBatchExpiry>>([]);

  final RegistrationApis _authApi = RegistrationApis();

  DateTime? _lastPaymentInitiatedAt;
  bool _isInitialized = false;
  Future<double?>? _ongoingRefreshFuture;

  CreditService._internal();

  /// Initialize observer on app startup
  void initialize() {
    if (_isInitialized) return;
    _isInitialized = true;
    WidgetsBinding.instance.addObserver(this);
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _isInitialized = false;
  }

  /// Manually update credit balance in memory (e.g. from profile fetch, Play Store, or AdMob)
  void updateCredits(double newBalance) {
    if (creditsNotifier.value != newBalance) {
      creditsNotifier.value = newBalance;
    }
  }

  /// Manually update paymentProcessing state
  void updatePaymentProcessing(bool isProcessing) {
    if (paymentProcessingNotifier.value != isProcessing) {
      paymentProcessingNotifier.value = isProcessing;
    }
  }

  /// Manually update credit expiry info (days remaining, expiring credit balance, and batches)
  void updateExpiryInfo(
    int? daysRemaining,
    double? expiringCredits, [
    List<CreditBatchExpiry>? batches,
  ]) {
    expiryDaysNotifier.value = daysRemaining;
    expiringCreditsNotifier.value = expiringCredits;
    if (batches != null) {
      expiringBatchesNotifier.value = batches;
    } else if (daysRemaining != null &&
        expiringCredits != null &&
        expiringCredits > 0) {
      expiringBatchesNotifier.value = [
        CreditBatchExpiry(
          amount: expiringCredits,
          daysRemaining: daysRemaining,
        ),
      ];
    } else {
      expiringBatchesNotifier.value = [];
    }
  }

  /// Mark that a payment was just initiated (e.g. Google Play purchase or checkout opened)
  void notifyPaymentInitiated() {
    _lastPaymentInitiatedAt = DateTime.now();
    paymentProcessingNotifier.value = true;
  }

  /// Refetch credits from backend (/user/refresh-credits)
  Future<double?> refreshCredits({bool isBackground = false}) async {
    // If a request is already in-flight, return the ongoing future to prevent duplicate requests
    if (_ongoingRefreshFuture != null) {
      return _ongoingRefreshFuture;
    }

    _ongoingRefreshFuture = _performRefresh(isBackground: isBackground);
    try {
      return await _ongoingRefreshFuture;
    } finally {
      _ongoingRefreshFuture = null;
    }
  }

  Future<double?> _performRefresh({required bool isBackground}) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return null;
      }

      if (!isBackground) {
        isRefreshingNotifier.value = true;
      }

      final result = await _authApi.refreshCredits();
      if (result != null) {
        final double newBalance = (result['creditBalance'] as num).toDouble();
        final bool isProcessing = result['paymentProcessing'] as bool? ?? false;
        final int? expiryDays = result['expiryDaysRemaining'] as int?;
        final double? expiring = (result['expiringCredits'] as num?)?.toDouble();

        List<CreditBatchExpiry> batches = [];
        if (result['expiringBatches'] is List) {
          batches = (result['expiringBatches'] as List)
              .map((e) => CreditBatchExpiry.fromJson(e as Map<String, dynamic>))
              .where((b) => b.amount > 0 && b.daysRemaining > 0)
              .toList();
        } else if (expiryDays != null && expiring != null && expiring > 0) {
          batches = [
            CreditBatchExpiry(
              amount: expiring,
              daysRemaining: expiryDays,
            ),
          ];
        }

        creditsNotifier.value = newBalance;
        paymentProcessingNotifier.value = isProcessing;
        expiryDaysNotifier.value = expiryDays;
        expiringCreditsNotifier.value = expiring;
        expiringBatchesNotifier.value = batches;

        // If backend confirmed payment was processed, clear payment-initiated timestamp
        if (!isProcessing) {
          _lastPaymentInitiatedAt = null;
        }

        return newBalance;
      }
      return null;
    } catch (e) {
      debugPrint("❌ CreditService.refreshCredits error: $e");
      return null;
    } finally {
      if (!isBackground) {
        isRefreshingNotifier.value = false;
      }
    }
  }

  /// Automatically triggered by Flutter when the app lifecycle state changes
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      handleAppResumed();
    }
  }

  /// Handles app resume: immediately refetches credits, and schedules retry if payment was initiated
  Future<void> handleAppResumed() async {
    final token = await TokenStorage.getToken();
    if (token == null) return;

    // 1. Immediate refresh upon returning to the app
    await refreshCredits(isBackground: true);

    // 2. If payment was recently initiated (< 5 mins) or backend has paymentProcessing=true,
    // poll again to allow in-flight webhook confirmation to update database
    final bool recentlyInitiated = _lastPaymentInitiatedAt != null &&
        DateTime.now().difference(_lastPaymentInitiatedAt!).inMinutes < 5;

    if (paymentProcessingNotifier.value || recentlyInitiated) {
      // First retry after 2 seconds
      await Future.delayed(const Duration(milliseconds: 2000));
      await refreshCredits(isBackground: true);

      // Second retry after another 3 seconds if still processing or recently initiated
      final bool stillRecent = _lastPaymentInitiatedAt != null &&
          DateTime.now().difference(_lastPaymentInitiatedAt!).inMinutes < 5;

      if (paymentProcessingNotifier.value || stillRecent) {
        await Future.delayed(const Duration(milliseconds: 3000));
        await refreshCredits(isBackground: true);
      }
    }
  }
}

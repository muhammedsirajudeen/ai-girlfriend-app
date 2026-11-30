import 'dart:async';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:ai_girlfriend/api/PlayStoreApi.dart';
import 'package:ai_girlfriend/entity/PlayStoreConfig.dart';
import 'package:ai_girlfriend/services/CreditService.dart';

class PlayStoreService {
  static final PlayStoreService _instance = PlayStoreService._internal();
  factory PlayStoreService() => _instance;
  PlayStoreService._internal();

  final InAppPurchase _iap = InAppPurchase.instance;
  final PlayStoreApi _api = PlayStoreApi();

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Function(double newBalance)? _onPurchaseSuccess;
  Function(String error)? _onPurchaseError;
  BuildContext? _activeContext;

  bool _isInitialized = false;

  /// Initializes the In-App Purchase stream listener
  void initialize() {
    if (_isInitialized) return;
    _isInitialized = true;

    final Stream<List<PurchaseDetails>> purchaseUpdated = _iap.purchaseStream;
    _subscription = purchaseUpdated.listen(
      _handlePurchaseUpdates,
      onDone: () {
        _subscription?.cancel();
      },
      onError: (error) {
        debugPrint("❌ In-App Purchase Stream error: $error");
      },
    );
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _isInitialized = false;
  }

  /// Initiates purchase of a Play Store in-app product
  Future<void> buyProduct(
    BuildContext context,
    String productId, {
    Function(double newBalance)? onPurchased,
    Function(String error)? onError,
  }) async {
    initialize();
    _activeContext = context;
    _onPurchaseSuccess = onPurchased;
    _onPurchaseError = onError;

    try {
      final bool isAvailable = await _iap.isAvailable();

      if (!isAvailable) {
        debugPrint("ℹ️ Google Play Billing is not available on this device/environment. Offering testing checkout.");
        if (context.mounted) {
          _showSandboxPurchaseDialog(context, productId);
        }
        return;
      }

      // Query product details from Play Store
      final ProductDetailsResponse response = await _iap.queryProductDetails({productId});

      if (response.notFoundIDs.contains(productId) || response.productDetails.isEmpty) {
        debugPrint("ℹ️ Product '$productId' not found in Play Store (app may be in draft/internal test). Offering test checkout.");
        if (context.mounted) {
          _showSandboxPurchaseDialog(context, productId);
        }
        return;
      }

      final ProductDetails productDetails = response.productDetails.first;
      final PurchaseParam purchaseParam = PurchaseParam(productDetails: productDetails);

      // Consumable purchase allows buying credits multiple times
      await _iap.buyConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      debugPrint("❌ Error starting Play Store purchase: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error launching Google Play: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
      onError?.call(e.toString());
    }
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchaseDetailsList) async {
    for (final purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        if (_activeContext != null && _activeContext!.mounted) {
          ScaffoldMessenger.of(_activeContext!).showSnackBar(
            const SnackBar(
              content: Text("⏳ Processing Google Play payment..."),
              backgroundColor: Colors.blue,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else if (purchaseDetails.status == PurchaseStatus.error) {
        debugPrint("❌ Purchase error: ${purchaseDetails.error?.message}");
        if (_activeContext != null && _activeContext!.mounted) {
          ScaffoldMessenger.of(_activeContext!).showSnackBar(
            SnackBar(
              content: Text("Payment failed: ${purchaseDetails.error?.message ?? 'Cancelled'}"),
              backgroundColor: Colors.red,
            ),
          );
        }
        _onPurchaseError?.call(purchaseDetails.error?.message ?? "Purchase failed");
        if (purchaseDetails.pendingCompletePurchase) {
          await _iap.completePurchase(purchaseDetails);
        }
      } else if (purchaseDetails.status == PurchaseStatus.purchased ||
          purchaseDetails.status == PurchaseStatus.restored) {
        await _verifyAndCompletePurchase(purchaseDetails);
      } else if (purchaseDetails.status == PurchaseStatus.canceled) {
        if (_activeContext != null && _activeContext!.mounted) {
          ScaffoldMessenger.of(_activeContext!).showSnackBar(
            const SnackBar(
              content: Text("Payment was cancelled"),
              backgroundColor: Colors.grey,
            ),
          );
        }
      }
    }
  }

  Future<void> _verifyAndCompletePurchase(PurchaseDetails purchaseDetails) async {
    try {
      final token = purchaseDetails.verificationData.serverVerificationData;
      final orderId = purchaseDetails.purchaseID;
      final productId = purchaseDetails.productID;

      // Verify with backend
      final res = await _api.verifyPurchase(
        productId: productId,
        purchaseToken: token,
        orderId: orderId,
        packageName: "com.ciltriq.arikil",
      );

      // Complete / consume purchase so it can be bought again
      if (purchaseDetails.pendingCompletePurchase) {
        await _iap.completePurchase(purchaseDetails);
      }

      if (_activeContext != null && _activeContext!.mounted) {
        ScaffoldMessenger.of(_activeContext!).showSnackBar(
          SnackBar(
            content: Text("🎉 ${res.message}"),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      CreditService.instance.updateCredits(res.creditBalance);
      CreditService.instance.updateExpiryInfo(
        res.expiryDaysRemaining,
        res.expiringCredits,
        res.expiringBatches,
      );
      _onPurchaseSuccess?.call(res.creditBalance);
    } catch (e) {
      debugPrint("❌ Failed to verify purchase with backend: $e");
      if (_activeContext != null && _activeContext!.mounted) {
        ScaffoldMessenger.of(_activeContext!).showSnackBar(
          SnackBar(
            content: Text("Verification error: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
      _onPurchaseError?.call(e.toString());
    }
  }

  /// Development/Sandbox confirmation dialog for environments without Play Services
  void _showSandboxPurchaseDialog(BuildContext context, String productId) {
    final credits = PlayStoreConfig.productCredits[productId] ?? 50;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.shop_two, color: Colors.greenAccent),
            SizedBox(width: 8),
            Text("Google Play Billing", style: TextStyle(color: Colors.white, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Product: $productId",
              style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              "Reward: +$credits Credits",
              style: const TextStyle(color: Colors.pinkAccent, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              "Device is running in sandbox/testing mode. Confirm test payment to verify backend credit grant.",
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final fakeOrderId = "GPA.${DateTime.now().millisecondsSinceEpoch}";
              final fakeToken = "mock_play_token_${DateTime.now().millisecondsSinceEpoch}";

              try {
                final res = await _api.verifyPurchase(
                  productId: productId,
                  purchaseToken: fakeToken,
                  orderId: fakeOrderId,
                );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("🎉 ${res.message}"),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
                CreditService.instance.updateCredits(res.creditBalance);
      CreditService.instance.updateExpiryInfo(
        res.expiryDaysRemaining,
        res.expiringCredits,
        res.expiringBatches,
      );
      _onPurchaseSuccess?.call(res.creditBalance);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
                  );
                }
                _onPurchaseError?.call(e.toString());
              }
            },
            child: const Text("Confirm & Add Credits"),
          ),
        ],
      ),
    );
  }
}

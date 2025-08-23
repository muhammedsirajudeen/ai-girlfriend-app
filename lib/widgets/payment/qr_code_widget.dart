import 'package:ai_girlfriend/constants/ui_constants.dart';
import 'package:ai_girlfriend/entity/payment_config.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QRCodeWidget extends StatelessWidget {
  final String upiString;
  final String amount;
  final bool isTablet;
  final GlobalKey qrContainerKey;
  final Animation<double> pulseAnimation;

  const QRCodeWidget({
    super.key,
    required this.upiString,
    required this.amount,
    required this.isTablet,
    required this.qrContainerKey,
    required this.pulseAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: pulseAnimation.value,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(UIConstants.radiusXLarge),
              gradient: LinearGradient(
                colors: [
                  UIConstants.primaryGradientStart.withOpacity(0.2),
                  UIConstants.primaryGradientEnd.withOpacity(0.2),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: UIConstants.primaryGradientStart.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.all(4),
            child: RepaintBoundary(
              key: qrContainerKey,
              child: Container(
                padding: EdgeInsets.all(
                  isTablet
                      ? UIConstants.spacingXLarge
                      : UIConstants.spacingLarge,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(UIConstants.radiusLarge),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: UIConstants.spacingMedium),
                    // QR Code
                    QrImageView(
                      data: upiString,
                      version: QrVersions.auto,
                      size: isTablet
                          ? UIConstants.qrSizeTablet
                          : UIConstants.qrSizeMobile,
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      errorCorrectionLevel: QrErrorCorrectLevel.M,
                    ),
                    // Brand Name
                    ShaderMask(
                      shaderCallback: (bounds) =>
                          UIConstants.primaryGradient.createShader(bounds),
                      child: Text(
                        PaymentConfig.brandName,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isTablet ? 20 : 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: UIConstants.spacingSmall),
                    // Amount display
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: UIConstants.spacingMedium,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            UIConstants.primaryGradientStart.withOpacity(0.1),
                            UIConstants.primaryGradientEnd.withOpacity(0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(
                          UIConstants.radiusMedium,
                        ),
                      ),
                      child: Text(
                        "₹$amount",
                        style: TextStyle(
                          color: UIConstants.primaryGradientStart,
                          fontSize: isTablet ? 18 : 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

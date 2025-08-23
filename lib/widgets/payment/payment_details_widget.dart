import 'dart:ui' as ui;
import 'package:ai_girlfriend/constants/ui_constants.dart';
import 'package:ai_girlfriend/entity/payment_config.dart';
import 'package:flutter/material.dart';

class PaymentDetailsWidget extends StatelessWidget {
  final String amount;
  final String username;
  final bool isTablet;

  const PaymentDetailsWidget({
    super.key,
    required this.amount,
    required this.username,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: UIConstants.surfaceGradient,
        borderRadius: BorderRadius.circular(UIConstants.radiusLarge),
        border: Border.all(
          color: UIConstants.primaryGradientStart.withOpacity(0.2),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(UIConstants.radiusLarge),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Padding(
            padding: EdgeInsets.all(isTablet ? 20 : UIConstants.spacingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow("Amount:", "₹$amount"),
                SizedBox(
                  height: isTablet
                      ? UIConstants.spacingMedium
                      : UIConstants.spacingSmall,
                ),
                _buildDetailRow("To:", PaymentConfig.merchantName),
                SizedBox(
                  height: isTablet
                      ? UIConstants.spacingMedium
                      : UIConstants.spacingSmall,
                ),
                _buildDetailRow("UPI ID:", PaymentConfig.upiId),
                SizedBox(
                  height: isTablet
                      ? UIConstants.spacingMedium
                      : UIConstants.spacingSmall,
                ),
                _buildDetailRow("Note:", "AI Girlfriend Credits ($username)"),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: isTablet ? 100 : 80,
          child: Text(label, style: UIConstants.detailLabelStyle(isTablet)),
        ),
        Expanded(
          child: Text(value, style: UIConstants.detailValueStyle(isTablet)),
        ),
      ],
    );
  }
}

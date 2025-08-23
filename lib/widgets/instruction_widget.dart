import 'package:flutter/material.dart';
import '../constants/ui_constants.dart';

class InstructionWidget extends StatelessWidget {
  final bool showUPIApps;
  final bool isTablet;

  const InstructionWidget({
    super.key,
    required this.showUPIApps,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(
        isTablet ? UIConstants.spacingMedium : UIConstants.spacingMedium,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blue.shade900.withOpacity(0.3),
            Colors.indigo.shade900.withOpacity(0.3),
          ],
        ),
        borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
        border: Border.all(color: Colors.blue.shade600.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.blue.shade700,
              borderRadius: BorderRadius.circular(UIConstants.spacingSmall),
            ),
            child: Icon(
              Icons.info_outline,
              color: Colors.white,
              size: isTablet ? 18 : 16,
            ),
          ),
          SizedBox(
            width: isTablet
                ? UIConstants.spacingMedium
                : UIConstants.spacingSmall,
          ),
          Expanded(
            child: Text(
              _getInstructionText(),
              style: TextStyle(
                color: Colors.blue.shade100,
                fontSize: isTablet ? 14 : 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getInstructionText() {
    if (showUPIApps) {
      return "Select any UPI app to launch it directly. The app will open to its home screen where you can complete the payment.";
    } else {
      return "Scan this QR code with any UPI app (GPay, PhonePe, Paytm, etc.) to complete the payment. Credits will be added automatically after successful payment.";
    }
  }
}

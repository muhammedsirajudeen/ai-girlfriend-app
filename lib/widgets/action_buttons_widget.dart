import 'package:flutter/material.dart';
import '../constants/ui_constants.dart';

class ActionButtonsWidget extends StatelessWidget {
  final bool isTablet;
  final bool showUPIApps;
  final bool isDownloading;
  final VoidCallback onToggleUPIApps;
  final VoidCallback onDownload;

  const ActionButtonsWidget({
    super.key,
    required this.isTablet,
    required this.showUPIApps,
    required this.isDownloading,
    required this.onToggleUPIApps,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Primary Action Button
        _buildPrimaryButton(),

        // Download Button (only show when QR code is visible)
        if (!showUPIApps) ...[
          SizedBox(
            height: isTablet
                ? UIConstants.spacingMedium
                : UIConstants.spacingMedium,
          ),
          _buildDownloadButton(),
        ],
      ],
    );
  }

  Widget _buildPrimaryButton() {
    return Container(
      width: double.infinity,
      height: isTablet
          ? UIConstants.buttonHeightTablet
          : UIConstants.buttonHeightMobile,
      decoration: BoxDecoration(
        gradient: UIConstants.primaryGradient,
        borderRadius: BorderRadius.circular(UIConstants.radiusLarge),
        boxShadow: UIConstants.primaryShadow,
      ),
      child: ElevatedButton.icon(
        onPressed: onToggleUPIApps,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UIConstants.radiusLarge),
          ),
        ),
        icon: Icon(
          showUPIApps ? Icons.qr_code : Icons.account_balance_wallet,
          size: isTablet ? 24 : 20,
        ),
        label: Text(
          showUPIApps ? "Back to QR Code" : "Pay with UPI Apps",
          style: UIConstants.buttonTextStyle(isTablet),
        ),
      ),
    );
  }

  Widget _buildDownloadButton() {
    return Container(
      width: double.infinity,
      height: isTablet
          ? UIConstants.buttonHeightTablet
          : UIConstants.buttonHeightMobile,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UIConstants.radiusLarge),
        border: Border.all(color: UIConstants.primaryGradientStart, width: 2),
      ),
      child: OutlinedButton.icon(
        onPressed: isDownloading ? null : onDownload,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.transparent,
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UIConstants.radiusLarge),
          ),
        ),
        icon: isDownloading
            ? SizedBox(
                width: isTablet ? 24 : 20,
                height: isTablet ? 24 : 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    UIConstants.primaryGradientStart,
                  ),
                ),
              )
            : Icon(
                Icons.file_download,
                size: isTablet ? 24 : 20,
                color: UIConstants.primaryGradientStart,
              ),
        label: Text(
          isDownloading ? "Downloading..." : "Download QR Code",
          style: UIConstants.buttonTextStyle(
            isTablet,
          ).copyWith(color: UIConstants.primaryGradientStart),
        ),
      ),
    );
  }
}

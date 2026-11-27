import 'package:ai_girlfriend/constants/ui_constants.dart';
import 'package:ai_girlfriend/entity/payment_config.dart';
import 'package:ai_girlfriend/entity/upi_model.dart';
import 'package:ai_girlfriend/services/qr_service.dart';
import 'package:ai_girlfriend/services/upi_launcher.dart';
import 'package:ai_girlfriend/widgets/action_buttons_widget.dart';
import 'package:ai_girlfriend/widgets/custom_snackbar.dart';
import 'package:ai_girlfriend/widgets/instruction_widget.dart';
import 'package:ai_girlfriend/widgets/payment/payment_details_widget.dart';
import 'package:ai_girlfriend/widgets/payment/qr_code_widget.dart';
import 'package:ai_girlfriend/widgets/payment/ui_apps_grid.dart';
import 'package:ai_girlfriend/services/CreditService.dart';
import 'package:flutter/material.dart';

class QRPaymentDialog extends StatefulWidget {
  final String amount;
  final String username;
  final VoidCallback onPaymentInitiated;

  const QRPaymentDialog({
    super.key,
    required this.amount,
    required this.username,
    required this.onPaymentInitiated,
  });

  @override
  State<QRPaymentDialog> createState() => _QRPaymentDialogState();
}

class _QRPaymentDialogState extends State<QRPaymentDialog>
    with TickerProviderStateMixin {
  final GlobalKey _qrContainerKey = GlobalKey();
  bool _isDownloading = false;
  bool _showUPIApps = false;

  AnimationController? _pulseController;
  AnimationController? _slideController;
  Animation<double>? _pulseAnimation;
  Animation<Offset>? _slideAnimation;

  String get upiString => PaymentConfig.generateUpiString(
    amount: widget.amount,
    username: widget.username,
  );

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    // Pulse animation for QR code
    _pulseController = AnimationController(
      duration: UIConstants.animationDurationSlow,
      vsync: this,
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController!, curve: Curves.easeInOut),
    );

    _pulseController!.repeat(reverse: true);

    // Slide animation for UPI apps
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation =
        Tween<Offset>(
          begin: const Offset(1.0, 0.0), // Start from right
          end: Offset.zero, // End at center
        ).animate(
          CurvedAnimation(
            parent: _slideController!,
            curve: Curves.easeOutCubic,
          ),
        );
  }

  @override
  void dispose() {
    _pulseController?.dispose();
    _slideController?.dispose();
    super.dispose();
  }

  Future<void> _downloadQRCode() async {
    setState(() => _isDownloading = true);

    try {
      final error = await QRService.downloadQRCode(
        qrContainerKey: _qrContainerKey,
        amount: widget.amount,
      );

      if (error != null) {
        _showSnackBar(error, isError: true);
      } else {
        _showSnackBar("✨ QR code saved successfully!", isError: false);
      }
    } finally {
      setState(() => _isDownloading = false);
    }
  }

  Future<void> _handleUpiAppLaunch(UpiApp app) async {
    try {
      final result = await UpiLauncherService.launchUpiApp(app);

      switch (result) {
        case LaunchResult.success:
          _showSnackBar("🚀 Opening ${app.name}...", isError: false);
          widget.onPaymentInitiated();
          CreditService.instance.notifyPaymentInitiated();
          Navigator.of(context).pop();
          break;

        case LaunchResult.appNotInstalled:
          final playStoreOpened = await UpiLauncherService.openInPlayStore(
            app.packageName,
          );
          if (playStoreOpened) {
            _showSnackBar(
              "📱 ${app.name} not installed. Opening Play Store...",
              isError: false,
            );
          } else {
            _showSnackBar(
              "❌ ${app.name} not installed and cannot open Play Store",
              isError: true,
            );
          }
          break;

        case LaunchResult.launchFailed:
          _showSnackBar("Failed to open ${app.name}", isError: true);
          break;
      }
    } catch (e) {
      _showSnackBar("Failed to open ${app.name}: $e", isError: true);
    }
  }

  void _toggleUPIApps() {
    setState(() {
      _showUPIApps = !_showUPIApps;
    });

    // Animate the slide when showing UPI apps
    if (_showUPIApps) {
      _slideController!.forward();
    } else {
      _slideController!.reverse();
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    CustomSnackBar.show(context, message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isTablet = screenWidth > UIConstants.tabletBreakpoint;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isTablet ? 40 : 16,
        vertical: isTablet ? 40 : 20,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: isTablet ? 500 : screenWidth - 32,
          maxHeight: screenHeight * 0.9,
        ),
        decoration: BoxDecoration(
          gradient: UIConstants.backgroundGradient,
          borderRadius: BorderRadius.circular(UIConstants.radiusXLarge),
          border: Border.all(
            color: UIConstants.primaryGradientStart.withOpacity(0.3),
            width: 1.5,
          ),
          boxShadow: UIConstants.cardShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(UIConstants.radiusXLarge),
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(
                isTablet ? UIConstants.spacingXLarge : UIConstants.spacingLarge,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeader(isTablet),
                  SizedBox(
                    height: isTablet
                        ? UIConstants.spacingXLarge
                        : UIConstants.spacingLarge,
                  ),

                  // Content with proper animation handling
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0.0, 0.1),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                    child: _showUPIApps
                        ? _buildUPIAppsSection(isTablet)
                        : _buildQRSection(isTablet),
                  ),

                  SizedBox(
                    height: isTablet
                        ? UIConstants.spacingXLarge
                        : UIConstants.spacingLarge,
                  ),

                  // Action Buttons
                  ActionButtonsWidget(
                    isTablet: isTablet,
                    showUPIApps: _showUPIApps,
                    isDownloading: _isDownloading,
                    onToggleUPIApps: _toggleUPIApps,
                    onDownload: _downloadQRCode,
                  ),

                  SizedBox(
                    height: isTablet
                        ? UIConstants.spacingLarge
                        : UIConstants.spacingMedium,
                  ),

                  // Instructions
                  InstructionWidget(
                    showUPIApps: _showUPIApps,
                    isTablet: isTablet,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQRSection(bool isTablet) {
    return Column(
      key: const ValueKey('qr_section'),
      mainAxisSize: MainAxisSize.min,
      children: [
        QRCodeWidget(
          upiString: upiString,
          amount: widget.amount,
          isTablet: isTablet,
          qrContainerKey: _qrContainerKey,
          pulseAnimation: _pulseAnimation ?? AlwaysStoppedAnimation(1.0),
        ),
        SizedBox(
          height: isTablet
              ? UIConstants.spacingXLarge
              : UIConstants.spacingLarge,
        ),
        PaymentDetailsWidget(
          amount: widget.amount,
          username: widget.username,
          isTablet: isTablet,
        ),
      ],
    );
  }

  Widget _buildUPIAppsSection(bool isTablet) {
    return Column(
      key: const ValueKey('upi_section'),
      mainAxisSize: MainAxisSize.min,
      children: [
        UpiAppsGridWidget(
          isTablet: isTablet,
          onAppTap: _handleUpiAppLaunch,
          slideAnimation:
              _slideAnimation ?? AlwaysStoppedAnimation(Offset.zero),
        ),
      ],
    );
  }

  Widget _buildHeader(bool isTablet) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Colors.white, Colors.white],
            ).createShader(bounds),
            child: Text(
              "Pay ₹${widget.amount}",
              style: UIConstants.titleStyle(isTablet),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Container(
          decoration: BoxDecoration(
            color: UIConstants.surfaceDark,
            borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
          ),
          child: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(
              Icons.close,
              color: UIConstants.textSecondary,
              size: isTablet ? 28 : 24,
            ),
          ),
        ),
      ],
    );
  }
}

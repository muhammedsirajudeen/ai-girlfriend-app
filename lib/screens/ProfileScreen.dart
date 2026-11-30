import 'package:ai_girlfriend/screens/TransactionHistoryScreen.dart';
import 'package:ai_girlfriend/widgets/payment/qr_payment_dialog.dart';
import 'package:ai_girlfriend/widgets/payment/recharge_screen.dart';
import 'package:ai_girlfriend/widgets/AdRewardDialog.dart';
import 'package:ai_girlfriend/widgets/ReferralShareDialog.dart';
import 'package:ai_girlfriend/widgets/ReportContentDialog.dart';
import 'package:ai_girlfriend/widgets/ReportBugDialog.dart';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/screens/LoginScreen.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:ai_girlfriend/services/CreditService.dart';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/main.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with RouteAware {
  double credits = 0;
  String username = "";
  String email = "";
  String? gender;
  bool paymentProcessing = false;
  int? expiryDaysRemaining;
  double? expiringCredits;
  List<CreditBatchExpiry> expiringBatches = [];
  final _RegistrationApis = RegistrationApis();
  bool isLoading = true;
  bool isRefreshing = false;

  @override
  void initState() {
    super.initState();
    credits = CreditService.instance.creditsNotifier.value;
    paymentProcessing = CreditService.instance.paymentProcessingNotifier.value;
    expiryDaysRemaining = CreditService.instance.expiryDaysNotifier.value;
    expiringCredits = CreditService.instance.expiringCreditsNotifier.value;
    expiringBatches = CreditService.instance.expiringBatchesNotifier.value;
    CreditService.instance.creditsNotifier.addListener(_onCreditsChanged);
    CreditService.instance.paymentProcessingNotifier.addListener(_onPaymentProcessingChanged);
    CreditService.instance.expiryDaysNotifier.addListener(_onExpiryChanged);
    CreditService.instance.expiringBatchesNotifier.addListener(_onExpiryChanged);
    _loadUserData();
  }

  void _onCreditsChanged() {
    if (mounted) {
      setState(() {
        credits = CreditService.instance.creditsNotifier.value;
      });
    }
  }

  void _onPaymentProcessingChanged() {
    if (mounted) {
      setState(() {
        paymentProcessing = CreditService.instance.paymentProcessingNotifier.value;
      });
    }
  }

  void _onExpiryChanged() {
    if (mounted) {
      setState(() {
        expiryDaysRemaining = CreditService.instance.expiryDaysNotifier.value;
        expiringCredits = CreditService.instance.expiringCreditsNotifier.value;
        expiringBatches = CreditService.instance.expiringBatchesNotifier.value;
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final modalRoute = ModalRoute.of(context);
    if (modalRoute is PageRoute) {
      routeObserver.subscribe(this, modalRoute);
    }
  }

  @override
  void dispose() {
    CreditService.instance.creditsNotifier.removeListener(_onCreditsChanged);
    CreditService.instance.paymentProcessingNotifier.removeListener(_onPaymentProcessingChanged);
    CreditService.instance.expiryDaysNotifier.removeListener(_onExpiryChanged);
    CreditService.instance.expiringBatchesNotifier.removeListener(_onExpiryChanged);
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    // When returning to ProfileScreen from RechargeScreen or another route
    _refreshCredits(showFeedback: false);
  }

  Future<void> _loadUserData() async {
    await Future.delayed(const Duration(seconds: 1));
    final user = await _RegistrationApis.verifyProfile();
    if (user != null) {
      CreditService.instance.updateCredits(user.creditBalance);
      CreditService.instance.updatePaymentProcessing(user.paymentProcessing);
      CreditService.instance.updateExpiryInfo(
        user.expiryDaysRemaining,
        user.expiringCredits,
        user.expiringBatches,
      );
    }
    if (mounted) {
      setState(() {
        credits = user?.creditBalance ?? CreditService.instance.creditsNotifier.value;
        username = user?.username ?? "";
        email = user?.email ?? "";
        gender = user?.gender;
        expiryDaysRemaining = user?.expiryDaysRemaining ?? CreditService.instance.expiryDaysNotifier.value;
        expiringCredits = user?.expiringCredits ?? CreditService.instance.expiringCreditsNotifier.value;
        expiringBatches = user?.expiringBatches ?? CreditService.instance.expiringBatchesNotifier.value;
        isLoading = false;
        paymentProcessing = user?.paymentProcessing ?? CreditService.instance.paymentProcessingNotifier.value;
      });
    }
  }

  Future<void> _refreshCredits({bool showFeedback = true}) async {
    setState(() => isRefreshing = true);
    final result = await CreditService.instance.refreshCredits();
    if (mounted) {
      setState(() {
        credits = CreditService.instance.creditsNotifier.value;
        paymentProcessing = CreditService.instance.paymentProcessingNotifier.value;
        expiryDaysRemaining = CreditService.instance.expiryDaysNotifier.value;
        expiringCredits = CreditService.instance.expiringCreditsNotifier.value;
        expiringBatches = CreditService.instance.expiringBatchesNotifier.value;
        isRefreshing = false;
      });
      if (showFeedback) {
        if (result != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Credits refreshed successfully!"),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Failed to refresh credits"),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    }
  }

  void _showQRPayment(String amount) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => QRPaymentDialog(
        amount: amount,
        username: username,
        onPaymentInitiated: () {
          setState(() => paymentProcessing = true);
          CreditService.instance.notifyPaymentInitiated();
          _RegistrationApis.paymentProcessing();
        },
      ),
    );
  }

  void _watchAdForCredits() {
    AdRewardDialog.show(
      context,
      onRewardEarned: (newBalance) {
        CreditService.instance.updateCredits(newBalance);
        setState(() {
          credits = newBalance;
        });
      },
    );
  }

  void _openReferralShareDialog() {
    ReferralShareDialog.show(
      context,
      onCreditsUpdated: () => _refreshCredits(showFeedback: false),
    );
  }

  void _goToRecharge() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            RechargeScreen(username: username, onRecharge: _showQRPayment),
      ),
    ).then((_) {
      _refreshCredits(showFeedback: false);
    });
  }

  void _goToTransactionHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TransactionHistoryScreen(),
      ),
    );
  }

  void _openReportContentDialog() {
    ReportContentDialog.show(context);
  }

  void _openReportBugDialog() {
    ReportBugDialog.show(context, initialEmail: email);
  }

  List<CreditBatchExpiry> get _effectiveExpiringBatches {
    if (expiringBatches.isNotEmpty) {
      return expiringBatches;
    }
    if (expiryDaysRemaining != null &&
        expiryDaysRemaining! > 0 &&
        expiringCredits != null &&
        expiringCredits! > 0) {
      return [
        CreditBatchExpiry(
          amount: expiringCredits!,
          daysRemaining: expiryDaysRemaining!,
        ),
      ];
    }
    return [];
  }

  String _formatCreditAmount(double amount) {
    if (amount == amount.truncateToDouble()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(1);
  }

  Widget _buildCreditExpiryNudge() {
    final batches = _effectiveExpiringBatches;
    if (batches.isEmpty) return const SizedBox.shrink();

    final hasUrgent = batches.any((b) => b.daysRemaining <= 3);

    // Single batch: sleek, compact nudge pill
    if (batches.length == 1) {
      final b = batches.first;
      final isUrgent = b.daysRemaining <= 3;
      final amountStr = _formatCreditAmount(b.amount);
      final dayStr = "${b.daysRemaining} day${b.daysRemaining == 1 ? '' : 's'}";

      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isUrgent
              ? const Color(0xFFFF5722).withOpacity(0.14)
              : Colors.amber.withOpacity(0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isUrgent
                ? const Color(0xFFFF7043).withOpacity(0.5)
                : Colors.amber.withOpacity(0.38),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isUrgent ? Icons.timer_outlined : Icons.schedule_rounded,
              size: 14,
              color: isUrgent ? const Color(0xFFFF7043) : Colors.amberAccent,
            ),
            const SizedBox(width: 6),
            Text(
              "$amountStr credit${b.amount == 1 ? '' : 's'} expire in $dayStr",
              style: TextStyle(
                color: isUrgent ? const Color(0xFFFF8A65) : Colors.amberAccent,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    // Multiple batches: A stylish nudge container showing each expiring amount and validity
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: hasUrgent
            ? const Color(0xFF261814)
            : const Color(0xFF201B12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasUrgent
              ? const Color(0xFFFF7043).withOpacity(0.4)
              : Colors.amber.withOpacity(0.35),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasUrgent ? Icons.timer_outlined : Icons.schedule_rounded,
                size: 13,
                color: hasUrgent ? const Color(0xFFFF7043) : Colors.amberAccent,
              ),
              const SizedBox(width: 5),
              Text(
                "Expiring Credits",
                style: TextStyle(
                  color: hasUrgent ? const Color(0xFFFF8A65) : Colors.amberAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: batches.map((b) {
              final isUrgent = b.daysRemaining <= 3;
              final amountStr = _formatCreditAmount(b.amount);
              final dayStr = "${b.daysRemaining} day${b.daysRemaining == 1 ? '' : 's'}";

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: isUrgent
                      ? const Color(0xFFFF5722).withOpacity(0.2)
                      : Colors.amber.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isUrgent
                        ? const Color(0xFFFF7043).withOpacity(0.5)
                        : Colors.amber.withOpacity(0.35),
                    width: 0.9,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isUrgent) ...[
                      const Icon(
                        Icons.priority_high_rounded,
                        size: 12,
                        color: Color(0xFFFF8A65),
                      ),
                      const SizedBox(width: 3),
                    ],
                    Text(
                      "$amountStr credits in $dayStr",
                      style: TextStyle(
                        color: isUrgent
                            ? const Color(0xFFFFAB91)
                            : Colors.amber.shade200,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: const Color(0xFF0A0A0A),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: const Text(
              "Profile",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                icon: isRefreshing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.pinkAccent,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.refresh, color: Colors.pinkAccent),
                onPressed: isRefreshing ? null : _refreshCredits,
                tooltip: "Refresh Credits",
              ),
            ],
          ),
          body: isLoading
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Fetching your profile...",
                        style: TextStyle(
                          color: Colors.pinkAccent,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 20),
                      CircularProgressIndicator(
                        color: Colors.pinkAccent.shade200,
                      ),
                    ],
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      const SizedBox(height: 30),
                      Text(
                        username,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          email,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 14,
                          ),
                        ),
                      ],
                      if (gender != null && gender!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE91E63).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFE91E63).withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                gender!.toLowerCase() == "male"
                                    ? Icons.male_rounded
                                    : Icons.female_rounded,
                                size: 14,
                                color: const Color(0xFFE91E63),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                gender!.toLowerCase() == "male" ? "Male" : "Female",
                                style: const TextStyle(
                                  color: Color(0xFFE91E63),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        "$credits Credits 💕",
                        style: TextStyle(
                          color: Colors.pinkAccent.shade200,
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      _buildCreditExpiryNudge(),
                      const SizedBox(height: 16),
                      // Watch Ads Banner near Credits section
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFFE91E63).withOpacity(0.18),
                              const Color(0xFF2C152B),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFE91E63).withOpacity(0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.play_circle_fill_rounded,
                              color: Color(0xFFE91E63),
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Watch Ads for Free Credits",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "Earn +0.5 credits per ad (watch 5, 10, 20+)",
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.7),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: _watchAdForCredits,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFE91E63),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: const Text(
                                "+0.5 📺",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Invite Friends & Earn Free Credits Banner (Network Loop)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF00BCD4).withValues(alpha: 0.18),
                              const Color(0xFF14242B),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFF00BCD4).withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.share_outlined,
                              color: Color(0xFF00BCD4),
                              size: 30,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Invite & Earn Free Credits",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "Get +5 credits per friend! Friend gets +5 too.",
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.7),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: _openReferralShareDialog,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF00BCD4),
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: const Text(
                                "+5 🎁",
                                style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: ListView(
                          children: [
                            _buildProfileTile(
                              Icons.share,
                              "Invite Friends (+5 Free Credits)",
                              _openReferralShareDialog,
                            ),
                            _buildProfileTile(
                              Icons.play_circle_filled,
                              "Watch Ads (+0.5 Free Credits)",
                              _watchAdForCredits,
                            ),
                            _buildProfileTile(
                              Icons.payment,
                              "Recharge Credits",
                              _goToRecharge,
                            ),
                            _buildProfileTile(
                              Icons.history,
                              "Transaction History",
                              _goToTransactionHistory,
                            ),
                            _buildProfileTile(
                              Icons.flag_outlined,
                              "Report Offensive Content",
                              _openReportContentDialog,
                            ),
                            _buildProfileTile(
                              Icons.bug_report_outlined,
                              "Report a Bug",
                              _openReportBugDialog,
                            ),
                            _buildProfileTile(Icons.logout, "Logout", () {
                              TokenStorage.clearToken();
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const LoginScreen(),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        if (paymentProcessing)
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.pinkAccent, width: 1),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.pinkAccent,
                      strokeWidth: 2,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      "Payment is being processed...",
                      style: TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildProfileTile(IconData icon, String title, VoidCallback onTap) {
    return Card(
      color: Colors.grey.shade900.withOpacity(0.7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: Icon(icon, color: Colors.pinkAccent),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: Colors.white70,
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }
}

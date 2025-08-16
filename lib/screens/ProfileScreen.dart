import 'dart:io';
import 'package:ai_girlfriend/screens/LoginScreen.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  double credits = 0;
  String username = "";
  bool paymentProcessing = false;
  final _RegistrationApis = RegistrationApis();
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    await Future.delayed(const Duration(seconds: 1));
    final user = await _RegistrationApis.verifyProfile();
    setState(() {
      credits = user?.creditBalance ?? 0;
      username = user?.username ?? "";
      isLoading = false;
      paymentProcessing = user?.paymentProcessing ?? false;
    });
  }

  Future<void> _launchGooglePay(String amount) async {
    try {
      setState(() => paymentProcessing = true);

      final gpayUrl =
          "upi://pay?pa=siraju786@axl&pn=$username&tn=AI+Girlfriend+Credits&am=$amount&cu=INR";
      final uri = Uri.parse(gpayUrl);

      if (Platform.isAndroid) {
        final bool launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!launched) _redirectToPlayStore();
      } else {
        _showPaymentFallback(amount);
      }

      await _RegistrationApis.paymentProcessing();
    } catch (e) {
      print('Error launching GPay: $e');
      _showPaymentFallback(amount);
    } finally {
      setState(() => paymentProcessing = false);
      _loadUserData();
    }
  }

  Future<void> _redirectToPlayStore() async {
    const playStoreUrl =
        "https://play.google.com/store/apps/details?id=com.google.android.apps.nbu.paisa.user";
    final uri = Uri.parse(playStoreUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showPaymentFallback(String amount) {
    const String yourUpiId = "muhammedsirajudeen29@axl";
    const String yourName = "Sirajudeen";

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title: const Text(
          "Payment Options",
          style: TextStyle(color: Colors.pinkAccent),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Amount: ₹$amount",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Please use any UPI app to pay:",
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.account_circle,
                        color: Colors.pinkAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          yourUpiId,
                          style: const TextStyle(
                            color: Colors.pinkAccent,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Name: $yourName",
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Note: AI Girlfriend Credits",
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              "💡 After payment, please share a screenshot for credit update",
              style: TextStyle(color: Colors.orange, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK", style: TextStyle(color: Colors.pinkAccent)),
          ),
        ],
      ),
    );
  }

  void _goToRecharge() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RechargeScreen(onRecharge: _launchGooglePay),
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
          ),
          body: isLoading
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Fetching your sexy profile...",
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
                      const SizedBox(height: 12),
                      Text(
                        "$credits Credits 💕",
                        style: TextStyle(
                          color: Colors.pinkAccent.shade200,
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 40),
                      Expanded(
                        child: ListView(
                          children: [
                            _buildProfileTile(
                              Icons.payment,
                              "Recharge Credits",
                              _goToRecharge,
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

        // Non-blocking payment feedback at bottom (fixed)
        // Non-blocking payment feedback at bottom (responsive)
        if (paymentProcessing)
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width - 40,
                maxHeight: 120, // limit height so it never grows too tall
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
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
                    Expanded(
                      child: Text(
                        "Payment is being processed...",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                        ),
                        softWrap: true,
                      ),
                    ),
                  ],
                ),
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

/// Recharge Screen Widget
class RechargeScreen extends StatelessWidget {
  final Function(String) onRecharge;
  const RechargeScreen({super.key, required this.onRecharge});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> packs = [
      {"amount": 50, "credits": (50 / 0.25).toInt()},
      {"amount": 100, "credits": (100 / 0.25).toInt()},
      {"amount": 200, "credits": (200 / 0.25).toInt()},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        title: const Text(
          "Recharge Credits",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: packs.map((pack) {
            return Card(
              color: Colors.grey.shade900,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              margin: const EdgeInsets.symmetric(vertical: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                leading: const Icon(
                  Icons.favorite,
                  color: Colors.pinkAccent,
                  size: 32,
                ),
                title: Text(
                  "₹${pack["amount"]} Pack",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  "${pack["credits"]} messages 💌",
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing: ElevatedButton(
                  onPressed: () => onRecharge(pack["amount"].toString()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Buy",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

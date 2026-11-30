import 'package:ai_girlfriend/entity/PlayStoreConfig.dart';
import 'package:ai_girlfriend/services/CreditService.dart';
import 'package:ai_girlfriend/services/PlayStoreService.dart';
import 'package:ai_girlfriend/widgets/AdRewardDialog.dart';
import 'package:ai_girlfriend/widgets/ReferralShareDialog.dart';
import 'package:flutter/material.dart';

class RechargeScreen extends StatelessWidget {
  final String username;
  final Function(String) onRecharge;

  const RechargeScreen({
    super.key,
    required this.username,
    required this.onRecharge,
  });

  Future<void> _launchPlayStorePurchase(BuildContext context, String amount) async {
    try {
      final productId = PlayStoreConfig.getProductId(amount);

      if (productId == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("❌ Invalid recharge amount"),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      await PlayStoreService().buyProduct(
        context,
        productId,
        onPurchased: (newBalance) {
          CreditService.instance.updateCredits(newBalance);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("🎉 Recharge successful! New balance: ${newBalance.toStringAsFixed(2)} credits (Valid for 30 days)"),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        onError: (err) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("❌ Payment error: $err"),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("❌ Error: ${e.toString()}"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;
    final isTablet = screenWidth > 600;

    final List<Map<String, dynamic>> packs = [
      {
        "amount": "50",
        "credits": "50",
        "isOffer": true,
        "messages": 200,
        "discount": "POPULAR",
        "popular": true,
      },
      {
        "amount": "100",
        "credits": "100",
        "messages": 400,
        "isOffer": false,
        "popular": false,
      },
      {
        "amount": "200",
        "credits": "200",
        "messages": 800,
        "isOffer": false,
        "popular": false,
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        title: Text(
          "Recharge Credits",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: isTablet ? 22 : 18,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Colors.white,
            size: isTablet ? 28 : 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isTablet ? 32 : (isSmallScreen ? 16 : 20),
            vertical: 16,
          ),
          child: Column(
            children: [
              // Usage Info Card
              Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  maxWidth: isTablet ? 600 : double.infinity,
                ),
                padding: EdgeInsets.all(
                  isTablet ? 24 : (isSmallScreen ? 16 : 20),
                ),
                margin: EdgeInsets.only(bottom: isTablet ? 32 : 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.grey.shade800.withOpacity(0.8),
                      Colors.grey.shade900,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.grey.shade700.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      "Credit Usage",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isTablet ? 18 : (isSmallScreen ? 14 : 16),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: isTablet ? 20 : 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildUsageItem(
                          "💬",
                          "0.25",
                          "per chat",
                          isSmallScreen,
                          isTablet,
                        ),
                        Container(
                          width: 1,
                          height: isTablet ? 50 : 40,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                Colors.grey.shade600,
                                Colors.transparent,
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        _buildUsageItem(
                          "🎨",
                          "1",
                          "customization",
                          isSmallScreen,
                          isTablet,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Free Ad Reward Card
              Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  maxWidth: isTablet ? 600 : double.infinity,
                ),
                margin: EdgeInsets.only(bottom: isTablet ? 20 : 16),
                padding: EdgeInsets.all(isTablet ? 20 : 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFE91E63).withOpacity(0.2),
                      const Color(0xFF1E1E2E),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFE91E63).withOpacity(0.5),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE91E63).withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_circle_fill,
                        color: Color(0xFFE91E63),
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  "Watch Ads for Credits",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade800,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  "FREE",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "+0.5 Credits per ad. Watch 5, 10, or 20 ads to stack credits!",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE91E63),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        AdRewardDialog.show(
                          context,
                          onRewardEarned: (newBalance) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("🎉 +0.50 Credits added! Balance: ${newBalance.toStringAsFixed(2)}"),
                                backgroundColor: Colors.green.shade700,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                        );
                      },
                      child: const Text(
                        "Watch 📺",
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

              // Invite & Earn Referral Loop Card
              Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  maxWidth: isTablet ? 600 : double.infinity,
                ),
                margin: EdgeInsets.only(bottom: isTablet ? 20 : 16),
                padding: EdgeInsets.all(isTablet ? 20 : 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF00BCD4).withValues(alpha: 0.2),
                      const Color(0xFF142028),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF00BCD4).withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00BCD4).withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.share_outlined,
                        color: Color(0xFF00BCD4),
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  "Invite Friends",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF00BCD4),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  "+5 BONUS",
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "Get +5 credits per friend who joins! They get +5 too.",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00BCD4),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        ReferralShareDialog.show(context);
                      },
                      child: const Text(
                        "Invite 🎁",
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 30-Day Expiry Policy Notice Banner
              Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  maxWidth: isTablet ? 600 : double.infinity,
                ),
                margin: EdgeInsets.only(bottom: isTablet ? 18 : 14),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.amber.withOpacity(0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      color: Colors.amberAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Recharged credits are valid for 30 days from purchase. Ad & invite credits never expire!",
                        style: TextStyle(
                          color: Colors.amber.shade200,
                          fontSize: isTablet ? 13 : 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Recharge Packs
              Expanded(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: isTablet ? 600 : double.infinity,
                  ),
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: packs.length,
                    itemBuilder: (context, index) {
                      final pack = packs[index];
                      return Container(
                        margin: EdgeInsets.only(bottom: isTablet ? 20 : 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: pack["isOffer"]
                                ? [
                                    const Color(0xFF1A1A2E).withOpacity(0.9),
                                    Colors.grey.shade900,
                                  ]
                                : [
                                    const Color(0xFF2A2A2A).withOpacity(0.8),
                                    Colors.grey.shade900,
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: pack["isOffer"]
                              ? Border.all(
                                  color: Colors.pinkAccent.withOpacity(0.6),
                                  width: 2,
                                )
                              : Border.all(
                                  color: Colors.grey.shade700.withOpacity(0.3),
                                  width: 1,
                                ),
                          boxShadow: pack["isOffer"]
                              ? [
                                  BoxShadow(
                                    color: Colors.pinkAccent.withOpacity(0.1),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ]
                              : [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                        ),
                        child: Stack(
                          children: [
                            // Offer badge
                            if (pack["isOffer"])
                              Positioned(
                                top: -1,
                                right: isTablet ? 24 : 16,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isTablet ? 16 : 12,
                                    vertical: isTablet ? 6 : 4,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.amber.shade600,
                                        Colors.amber.shade700,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.amber.withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    pack["discount"] ?? "OFFER",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isTablet
                                          ? 14
                                          : (isSmallScreen ? 10 : 12),
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ),

                            // Popular badge
                            if (pack["popular"])
                              Positioned(
                                top: isTablet ? 16 : 12,
                                left: isTablet ? 24 : 16,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isTablet ? 12 : 8,
                                    vertical: isTablet ? 4 : 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.pinkAccent.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.pinkAccent.withOpacity(0.5),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    "MOST POPULAR",
                                    style: TextStyle(
                                      color: Colors.pinkAccent,
                                      fontSize: isTablet
                                          ? 12
                                          : (isSmallScreen ? 8 : 10),
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                              ),

                            Padding(
                              padding: EdgeInsets.all(
                                isTablet ? 24 : (isSmallScreen ? 16 : 20),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top spacing for popular badge
                                  if (pack["popular"])
                                    SizedBox(height: isTablet ? 20 : 16),

                                  Row(
                                    children: [
                                      // Price section
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // Price row with enhanced styling
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.baseline,
                                              textBaseline:
                                                  TextBaseline.alphabetic,
                                              children: [
                                                // Currency symbol
                                                Text(
                                                  "₹",
                                                  style: TextStyle(
                                                    color: pack["isOffer"]
                                                        ? Colors.pinkAccent
                                                        : Colors.white,
                                                    fontSize: isTablet
                                                        ? 24
                                                        : (isSmallScreen
                                                              ? 18
                                                              : 20),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                // Main price
                                                Text(
                                                  "${pack["amount"]}",
                                                  style: TextStyle(
                                                    color: pack["isOffer"]
                                                        ? Colors.pinkAccent
                                                        : Colors.white,
                                                    fontSize: isTablet
                                                        ? 36
                                                        : (isSmallScreen
                                                              ? 28
                                                              : 32),
                                                    fontWeight: FontWeight.bold,
                                                    letterSpacing: -0.5,
                                                  ),
                                                ),
                                                // Original price (if offer and has originalPrice)
                                                if (pack["isOffer"] && pack["originalPrice"] != null)
                                                  Padding(
                                                    padding: EdgeInsets.only(
                                                      left: isTablet ? 12 : 8,
                                                    ),
                                                    child: Text(
                                                      "₹${pack["originalPrice"]}",
                                                      style: TextStyle(
                                                        color: Colors
                                                            .grey
                                                            .shade500,
                                                        fontSize: isTablet
                                                            ? 16
                                                            : (isSmallScreen
                                                                  ? 12
                                                                  : 14),
                                                        decoration:
                                                            TextDecoration
                                                                .lineThrough,
                                                        decorationColor: Colors
                                                            .grey
                                                            .shade500,
                                                        decorationThickness: 2,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),

                                            SizedBox(height: isTablet ? 12 : 8),

                                            // Credits info
                                            Text(
                                              "${pack["credits"]} Credits",
                                              style: TextStyle(
                                                color: Colors.grey.shade300,
                                                fontSize: isTablet
                                                    ? 18
                                                    : (isSmallScreen ? 14 : 16),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),

                                            SizedBox(height: isTablet ? 8 : 4),

                                            // Messages info
                                            Text(
                                              "~${pack["messages"]} messages",
                                              style: TextStyle(
                                                color: Colors.grey.shade500,
                                                fontSize: isTablet
                                                    ? 14
                                                    : (isSmallScreen ? 10 : 12),
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),

                                            const SizedBox(height: 6),

                                            // 30 days validity info
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.timer_outlined,
                                                  size: isTablet ? 14 : 12,
                                                  color: Colors.amberAccent,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  "Valid for 30 days",
                                                  style: TextStyle(
                                                    color: Colors.amberAccent.shade100,
                                                    fontSize: isTablet ? 12 : 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),

                                      // Buy button
                                      Container(
                                        margin: EdgeInsets.only(
                                          left: isTablet ? 20 : 16,
                                        ),
                                        child: ElevatedButton(
                                          onPressed: () => _launchPlayStorePurchase(
                                            context,
                                            pack["amount"],
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: pack["isOffer"]
                                                ? Colors.pinkAccent
                                                : Colors.grey.shade700,
                                            foregroundColor: Colors.white,
                                            padding: EdgeInsets.symmetric(
                                              horizontal: isTablet ? 32 : 24,
                                              vertical: isTablet ? 16 : 12,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            elevation: pack["isOffer"] ? 8 : 2,
                                            shadowColor: pack["isOffer"]
                                                ? Colors.pinkAccent.withOpacity(
                                                    0.4,
                                                  )
                                                : Colors.black26,
                                          ),
                                          child: Text(
                                            "Buy",
                                            style: TextStyle(
                                              fontSize: isTablet
                                                  ? 18
                                                  : (isSmallScreen ? 14 : 16),
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUsageItem(
    String emoji,
    String value,
    String label,
    bool isSmallScreen,
    bool isTablet,
  ) {
    return Column(
      children: [
        Text(
          emoji,
          style: TextStyle(fontSize: isTablet ? 32 : (isSmallScreen ? 24 : 28)),
        ),
        SizedBox(height: isTablet ? 12 : 8),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: TextStyle(
                  color: Colors.pinkAccent,
                  fontSize: isTablet ? 18 : (isSmallScreen ? 14 : 16),
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextSpan(
                text: " credits\n$label",
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: isTablet ? 14 : (isSmallScreen ? 10 : 12),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

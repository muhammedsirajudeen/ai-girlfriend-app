import 'package:ai_girlfriend/widgets/payment/qr_payment_dialog.dart';
import 'package:flutter/material.dart';

class RechargeScreen extends StatelessWidget {
  final String username;
  final Function(String) onRecharge;

  const RechargeScreen({
    super.key,
    required this.username,
    required this.onRecharge,
  });

  void _showQRPayment(BuildContext context, String amount, String credits) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => QRPaymentDialog(
        amount: amount,
        username: username,
        onPaymentInitiated: () {
          // Handle payment initiation logic here
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Payment initiated for $credits credits!"),
              backgroundColor: Colors.pinkAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenWidth < 400;
    final isTablet = screenWidth > 600;

    final List<Map<String, dynamic>> packs = [
      {
        "amount": "39",
        "credits": "50",
        "originalPrice": 50,
        "isOffer": true,
        "messages": 200,
        "discount": "22% OFF",
        "popular": true,
      },
      {
        "amount": "99",
        "credits": "100",
        "messages": 400,
        "isOffer": false,
        "popular": false,
      },
      {
        "amount": "199",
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
                                                // Original price (if offer)
                                                if (pack["isOffer"])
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
                                          ],
                                        ),
                                      ),

                                      // Buy button
                                      Container(
                                        margin: EdgeInsets.only(
                                          left: isTablet ? 20 : 16,
                                        ),
                                        child: ElevatedButton(
                                          onPressed: () => _showQRPayment(
                                            context,
                                            pack["amount"],
                                            pack["credits"],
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

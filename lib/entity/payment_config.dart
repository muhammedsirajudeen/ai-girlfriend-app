class PaymentConfig {
  static const String upiId = "muhammedsirajudeen29@oksbi";
  static const String merchantName = "Airikil.ai";
  static const String currency = "INR";
  static const String brandName = "Arikil.ai";

  static String generateUpiString({
    required String amount,
    required String username,
  }) {
    final String transactionNote = "AI+Girlfriend+Credits+($amount)($username)";

    return "upi://pay?pa=$upiId&pn=$merchantName&tn=$transactionNote&am=$amount&cu=$currency";
  }

  static String generateQRFileName(String amount) {
    return 'Arikil_QR_Payment_₹${amount}_${DateTime.now().millisecondsSinceEpoch}.png';
  }
}

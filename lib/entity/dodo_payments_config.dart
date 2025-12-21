class DodoPaymentsConfig {
  // Product ID mapping for different recharge plans
  static const Map<String, String> productIds = {
    "39": "pdt_0NUZKUv5mk29axcAcecLT",   // 39 rupee plan
    "99": "pdt_0NUZKar5kN26VvqoSCPW7",   // 99 rupee plan
    "199": "pdt_0NUZKhBEJFZfVhgzJVwD0",  // 199 rupee plan
  };

  /// Get product ID for a given amount
  /// Returns null if amount is not mapped
  static String? getProductId(String amount) {
    return productIds[amount];
  }

  /// Check if an amount has a valid product ID
  static bool hasProductId(String amount) {
    return productIds.containsKey(amount);
  }

  /// Get all available amounts
  static List<String> getAvailableAmounts() {
    return productIds.keys.toList();
  }
}

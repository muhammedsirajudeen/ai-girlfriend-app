class DodoPaymentsConfig {
  // Product ID mapping for different recharge plans
  static const Map<String, String> productIds = {
    "50": "pdt_0NUZKUv5mk29axcAcecLT",   // 50 rupee plan -> 50 credits
    "100": "pdt_0NUZKar5kN26VvqoSCPW7",  // 100 rupee plan -> 100 credits
    "200": "pdt_0NUZKhBEJFZfVhgzJVwD0",  // 200 rupee plan -> 200 credits
    // Backward compatibility mappings
    "39": "pdt_0NUZKUv5mk29axcAcecLT",
    "99": "pdt_0NUZKar5kN26VvqoSCPW7",
    "199": "pdt_0NUZKhBEJFZfVhgzJVwD0",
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

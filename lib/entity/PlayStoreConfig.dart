class PlayStoreConfig {
  // Google Play in-app product IDs
  static const String product50Credits = "credits_50";
  static const String product100Credits = "credits_100";
  static const String product200Credits = "credits_200";

  // Product ID mapping for recharge amounts
  static const Map<String, String> productIds = {
    "50": product50Credits,   // 50 rupee plan -> 50 credits
    "100": product100Credits, // 100 rupee plan -> 100 credits
    "200": product200Credits, // 200 rupee plan -> 200 credits
    // Backward compatibility mappings
    "39": product50Credits,
    "99": product100Credits,
    "199": product200Credits,
  };

  static const Map<String, int> productCredits = {
    product50Credits: 50,
    product100Credits: 100,
    product200Credits: 200,
  };

  static const Set<String> allProductIds = {
    product50Credits,
    product100Credits,
    product200Credits,
  };

  /// Get Google Play product ID for a given amount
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

// Backward compatibility alias for DodoPaymentsConfig
class DodoPaymentsConfig {
  static String? getProductId(String amount) => PlayStoreConfig.getProductId(amount);
  static bool hasProductId(String amount) => PlayStoreConfig.hasProductId(amount);
  static List<String> getAvailableAmounts() => PlayStoreConfig.getAvailableAmounts();
}

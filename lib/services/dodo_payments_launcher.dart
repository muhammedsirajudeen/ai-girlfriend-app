import 'package:url_launcher/url_launcher.dart';
import 'package:ai_girlfriend/services/CreditService.dart';

enum DodoPaymentResult { success, launchFailed }

class DodoPaymentsLauncher {
  /// Launches Dodo Payments checkout URL in external browser
  /// Returns DodoPaymentResult indicating success or failure
  static Future<DodoPaymentResult> launchCheckout(String checkoutUrl) async {
    try {
      final Uri checkoutUri = Uri.parse(checkoutUrl);

      // Try to launch with platformDefault mode first (works better on Android)
      bool launched = await launchUrl(
        checkoutUri,
        mode: LaunchMode.platformDefault,
      );

      if (launched) {
        CreditService.instance.notifyPaymentInitiated();
        return DodoPaymentResult.success;
      }

      // Fallback: try external application mode
      if (await canLaunchUrl(checkoutUri)) {
        launched = await launchUrl(
          checkoutUri,
          mode: LaunchMode.externalApplication,
        );
        
        if (launched) {
          CreditService.instance.notifyPaymentInitiated();
          return DodoPaymentResult.success;
        }
      }

      print("❌ Cannot launch checkout URL: $checkoutUrl");
      return DodoPaymentResult.launchFailed;
    } catch (e) {
      print("❌ Error launching checkout: $e");
      return DodoPaymentResult.launchFailed;
    }
  }
}

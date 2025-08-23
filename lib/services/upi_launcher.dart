import 'package:ai_girlfriend/entity/upi_model.dart';
import 'package:url_launcher/url_launcher.dart';

enum LaunchResult { success, appNotInstalled, launchFailed }

class UpiLauncherService {
  static Future<LaunchResult> launchUpiApp(UpiApp app) async {
    try {
      // Try custom scheme first
      if (app.customScheme != null) {
        final customUri = Uri.parse(app.customScheme!);
        if (await canLaunchUrl(customUri)) {
          try {
            await launchUrl(customUri, mode: LaunchMode.externalApplication);
            return LaunchResult.success;
          } catch (e) {
            print('Custom scheme failed: $e');
          }
        }
      }

      // Try intent URI
      final Uri intentUri = Uri.parse(
        'intent://launch/#Intent;package=${app.packageName};scheme=android-app;end',
      );
      if (await canLaunchUrl(intentUri)) {
        try {
          await launchUrl(intentUri, mode: LaunchMode.externalApplication);
          return LaunchResult.success;
        } catch (e) {
          print('Intent launch failed: $e');
        }
      }

      // Try basic scheme
      final Uri basicUri = Uri.parse('android-app://${app.packageName}');
      if (await canLaunchUrl(basicUri)) {
        try {
          await launchUrl(basicUri, mode: LaunchMode.externalApplication);
          return LaunchResult.success;
        } catch (e) {
          print('Basic scheme failed: $e');
        }
      }

      return LaunchResult.appNotInstalled;
    } catch (e) {
      print('UPI app launch failed: $e');
      return LaunchResult.launchFailed;
    }
  }

  static Future<bool> openInPlayStore(String packageName) async {
    final Uri playStoreUri = Uri.parse('market://details?id=$packageName');
    final Uri webPlayStoreUri = Uri.parse(
      'https://play.google.com/store/apps/details?id=$packageName',
    );

    try {
      if (await canLaunchUrl(playStoreUri)) {
        await launchUrl(playStoreUri, mode: LaunchMode.externalApplication);
        return true;
      } else if (await canLaunchUrl(webPlayStoreUri)) {
        await launchUrl(webPlayStoreUri, mode: LaunchMode.externalApplication);
        return true;
      }
      return false;
    } catch (e) {
      print('Play Store launch failed: $e');
      return false;
    }
  }
}

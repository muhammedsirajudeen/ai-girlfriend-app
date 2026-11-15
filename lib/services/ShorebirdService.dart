import 'package:flutter/foundation.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// Shorebird Code Push Service
/// Manages over-the-air Flutter code patches without requiring a full store release.
class ShorebirdService {
  ShorebirdService._();
  static final ShorebirdService instance = ShorebirdService._();

  final ShorebirdUpdater _updater = ShorebirdUpdater();

  /// Whether Shorebird engine is active (true in release Shorebird builds, false in standard Flutter debug)
  bool get isAvailable => _updater.isAvailable;

  /// Returns the current patch version number if one is applied
  Future<int?> getCurrentPatchNumber() async {
    try {
      if (!isAvailable) return null;
      final patch = await _updater.readCurrentPatch();
      return patch?.number;
    } catch (e) {
      debugPrint("⚠️ Shorebird error reading patch number: $e");
      return null;
    }
  }

  /// Checks for a new patch in the background and downloads it if available.
  /// The patch will be automatically applied the next time the user launches/restarts the app.
  Future<bool> checkForAndDownloadPatch() async {
    try {
      if (!isAvailable) {
        debugPrint("ℹ️ Shorebird Code Push is inactive in this build (normal for standard debug/simulator).");
        return false;
      }

      debugPrint("🔍 Checking for Shorebird patches...");
      final status = await _updater.checkForUpdate();

      if (status == UpdateStatus.outdated) {
        debugPrint("📥 New Shorebird patch detected. Downloading in background...");
        await _updater.update();
        debugPrint("✅ Shorebird patch downloaded! It will be active on next restart.");
        return true;
      } else if (status == UpdateStatus.restartRequired) {
        debugPrint("🔄 Shorebird patch already downloaded, restart required to apply.");
        return true;
      } else {
        debugPrint("👍 Shorebird: App is up to date (status: ${status.name}).");
      }
    } catch (e) {
      debugPrint("⚠️ Shorebird patch check bypassed/failed: $e");
    }
    return false;
  }
}

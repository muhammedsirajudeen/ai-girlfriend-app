import 'dart:io';
import 'dart:ui' as ui;
import 'package:ai_girlfriend/entity/payment_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class QRService {
  static const MethodChannel _channel = MethodChannel('channel:media_scanner');

  /// Resolves the app storage directory without requesting any media/photo permissions.
  /// Complies with Google Play's Scoped Storage and Photo & Video Permissions Policy.
  static Future<Directory?> _getStorageDirectory() async {
    Directory? storageDir;
    try {
      if (Platform.isAndroid) {
        storageDir = await getExternalStorageDirectory();
      }
      storageDir ??= await getApplicationDocumentsDirectory();
    } catch (e) {
      debugPrint("Error accessing storage directory: $e");
    }
    return storageDir;
  }

  static Future<void> _triggerMediaScan(String filePath) async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod('scanFile', {'path': filePath});
      } catch (e) {
        debugPrint('Media scan failed: $e');
      }
    }
  }

  /// Saves the generated QR code to app storage without runtime media/storage permissions.
  static Future<String?> downloadQRCode({
    required GlobalKey qrContainerKey,
    required String amount,
  }) async {
    try {
      // Capture QR code image from boundary
      RenderRepaintBoundary? boundary =
          qrContainerKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return "QR Code boundary not available";

      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) return "Failed to generate image";

      Uint8List pngBytes = byteData.buffer.asUint8List();

      // Get app storage directory (no storage/photo permissions required)
      final storageDir = await _getStorageDirectory();
      if (storageDir == null) return "Storage directory not found";

      // Save file
      final String fileName = PaymentConfig.generateQRFileName(amount);
      final File file = File('${storageDir.path}/$fileName');
      await file.writeAsBytes(pngBytes);

      // Trigger media scan so the file is indexed if in shared app storage
      await _triggerMediaScan(file.path);

      return null; // Success
    } catch (e) {
      return "Failed to save QR code: $e";
    }
  }
}

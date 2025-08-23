import 'dart:io';
import 'dart:ui' as ui;
import 'package:ai_girlfriend/entity/payment_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';

class QRService {
  static const MethodChannel _channel = MethodChannel('channel:media_scanner');

  static Future<bool> _requestStoragePermission() async {
    Permission permission;
    if (Platform.isAndroid) {
      final sdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
      permission = sdkInt >= 33 ? Permission.photos : Permission.storage;
    } else {
      permission = Permission.storage;
    }

    var status = await permission.status;
    if (!status.isGranted) {
      status = await permission.request();
    }
    return status.isGranted;
  }

  static Future<Directory?> _getStorageDirectory() async {
    Directory? downloadsDir;
    if (Platform.isAndroid) {
      downloadsDir = Directory('/storage/emulated/0/Download');
      if (!await downloadsDir.exists()) {
        downloadsDir = await getExternalStorageDirectory();
      }
    } else {
      downloadsDir = await getApplicationDocumentsDirectory();
    }
    return downloadsDir;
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

  static Future<String?> downloadQRCode({
    required GlobalKey qrContainerKey,
    required String amount,
  }) async {
    try {
      // Request permission
      final hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        return "Storage permission is required";
      }

      // Capture QR code image
      RenderRepaintBoundary boundary =
          qrContainerKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) return "Failed to generate image";

      Uint8List pngBytes = byteData.buffer.asUint8List();

      // Get storage directory
      final downloadsDir = await _getStorageDirectory();
      if (downloadsDir == null) return "Storage directory not found";

      // Save file
      final String fileName = PaymentConfig.generateQRFileName(amount);
      final File file = File('${downloadsDir.path}/$fileName');
      await file.writeAsBytes(pngBytes);

      // Trigger media scan
      await _triggerMediaScan(file.path);

      return null; // Success
    } catch (e) {
      return "Failed to save QR code: $e";
    }
  }
}

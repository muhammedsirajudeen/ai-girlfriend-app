import 'package:flutter/material.dart';

class UpiApp {
  final String name;
  final String packageName;
  final IconData icon;
  final Color color;
  final String? customScheme;

  const UpiApp({
    required this.name,
    required this.packageName,
    required this.icon,
    required this.color,
    this.customScheme,
  });

  static const List<UpiApp> popularApps = [
    UpiApp(
      name: 'Google Pay',
      packageName: 'com.google.android.apps.nbu.paisa.user',
      icon: Icons.payment,
      color: Colors.blue,
      customScheme: 'tez://upi',
    ),
    UpiApp(
      name: 'PhonePe',
      packageName: 'com.phonepe.app',
      icon: Icons.phone_android,
      color: Colors.purple,
      customScheme: 'phonepe://',
    ),
    UpiApp(
      name: 'Paytm',
      packageName: 'net.one97.paytm',
      icon: Icons.account_balance_wallet,
      color: Colors.indigo,
      customScheme: 'paytmmp://',
    ),
    UpiApp(
      name: 'Amazon Pay',
      packageName: 'in.amazon.mShop.android.shopping',
      icon: Icons.shopping_cart,
      color: Colors.orange,
    ),
    UpiApp(
      name: 'BHIM',
      packageName: 'in.org.npci.upiapp',
      icon: Icons.currency_rupee,
      color: Colors.green,
      customScheme: 'bhim://',
    ),
    UpiApp(
      name: 'WhatsApp Pay',
      packageName: 'com.whatsapp',
      icon: Icons.chat,
      color: Colors.green,
      customScheme: 'whatsapp://',
    ),
    UpiApp(
      name: 'Mobikwik',
      packageName: 'com.mobikwik_new',
      icon: Icons.mobile_friendly,
      color: Colors.red,
    ),
    UpiApp(
      name: 'Freecharge',
      packageName: 'com.freecharge.android',
      icon: Icons.flash_on,
      color: Colors.blue,
    ),
  ];
}

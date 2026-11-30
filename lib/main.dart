import 'package:ai_girlfriend/screens/GetStartedScreen.dart';
import 'package:ai_girlfriend/services/AdMobService.dart';
import 'package:ai_girlfriend/services/CreditService.dart';
import 'package:ai_girlfriend/services/FacebookService.dart';
import 'package:ai_girlfriend/services/PlayStoreService.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env"); // load .env file
  await FacebookService.initialize();
  await AdMobService.initialize();
  CreditService.instance.initialize();
  PlayStoreService().initialize();
  runApp(const MyApp());
}

final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arikil.ai',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),

      navigatorObservers: [routeObserver],
      home: GetStartedScreen(),
    );
  }
}

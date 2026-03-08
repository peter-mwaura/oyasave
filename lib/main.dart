import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/splash_screen.dart';
import 'providers/status_provider.dart';
import 'providers/ad_provider.dart';
import 'providers/premium_provider.dart';
import 'utils/theme.dart';

void main() {
  runApp(const OyaSaveApp());
}

class OyaSaveApp extends StatelessWidget {
  const OyaSaveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => StatusProvider()),
        ChangeNotifierProvider(create: (_) => AdProvider()),
        ChangeNotifierProvider(create: (_) => PremiumProvider()),
      ],
      child: MaterialApp(
        title: 'OyaSave',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.africanTheme,
        home: const SplashScreen(),
      ),
    );
  }
}

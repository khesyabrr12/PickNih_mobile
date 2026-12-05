import 'package:flutter/material.dart';
import 'package:frontend_picknih/screen/splash_screen.dart';
import 'package:frontend_picknih/theme/app_colors.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textDark,
          elevation: 1,
          scrolledUnderElevation: 1,
          surfaceTintColor: Colors.transparent,
          shadowColor: Color(0x14000000),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

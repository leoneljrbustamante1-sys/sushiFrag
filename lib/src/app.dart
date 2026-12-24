import 'package:flutter/material.dart';
import 'dashboard_page.dart';

class TeaHackApp extends StatelessWidget {
  const TeaHackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TeaHack TempRoot Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080C0A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00FF88),
          brightness: Brightness.dark,
        ),
        cardTheme: const CardThemeData(
          color: Color(0xFF111A15),
          elevation: 2,
          margin: EdgeInsets.all(8),
        ),
      ),
      home: const DashboardPage(),
    );
  }
}

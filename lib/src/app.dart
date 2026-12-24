import 'package:flutter/material.dart';
import 'dashboard_page.dart';

class TempRootManagerApp extends StatelessWidget {
  const TempRootManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF4CFF78);
    return MaterialApp(
      title: 'TeaHack TempRoot Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          brightness: Brightness.dark,
          surface: const Color(0xFF0B110D),
        ),
        scaffoldBackgroundColor: const Color(0xFF050805),
        useMaterial3: true,
        cardTheme: const CardTheme(
          color: Color(0xFF0D160F),
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF101B13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const DashboardPage(),
    );
  }
}

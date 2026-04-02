import 'package:flutter/material.dart';

import 'host_screen.dart';

class RemoteCinemaHostApp extends StatelessWidget {
  const RemoteCinemaHostApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFD7772C),
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF09111F),
      useMaterial3: true,
      cardTheme: const CardThemeData(
        color: Color(0xCC111D34),
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF101B30),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );

    return MaterialApp(
      title: 'Remote Cinema Host',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: const HostScreen(),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/map_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const AroundosaurApp());
}

class AroundosaurApp extends StatelessWidget {
  const AroundosaurApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aroundosaur',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const MapScreen(),
    );
  }

  ThemeData _buildTheme() {
    // Palette derived from the original app's Google Maps style colours:
    //   landscape.natural #63773d · landscape #5b7111 · poi.park #4f5f1a
    //   earth/road tones #847c64 · #5f5a4e
    const primary = Color(0xFF63773d);
    const surface = Color(0xFF2d3a0a);
    const background = Color(0xFF1a2405);
    const onSurface = Color(0xFFd4c9a8); // parchment / fossil white
    const secondary = Color(0xFF9e8b6a); // earth / fossil brown

    return ThemeData(
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: primary,
        onPrimary: onSurface,
        secondary: secondary,
        onSecondary: background,
        surface: surface,
        onSurface: onSurface,
        error: Color(0xFFcf6679),
        onError: Color(0xFF1a0010),
      ),
      scaffoldBackgroundColor: background,
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onSurface,
        elevation: 4,
      ),
    );
  }
}

import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Color(0xFF6366F1);      // Indigo
  static const Color secondary = Color(0xFF10B981);    // Emerald
  static const Color danger = Color(0xFFEF4444);       // Red
  static const Color warning = Color(0xFFF59E0B);      // Amber
  static const Color surface = Color(0xFF1E1E2E);      // Dark surface
  static const Color surfaceVariant = Color(0xFF2A2A3E);
  static const Color background = Color(0xFF13131F);   // Near-black bg

  // Channel colors
  static const Color channelInHouse = Color(0xFF10B981);
  static const Color channelTalabat = Color(0xFF3B82F6);
  static const Color channelZomato = Color(0xFFEF4444);
  static const Color channelUberEats = Color(0xFF1C9A3A);
  static const Color channelDeliveroo = Color(0xFF00CCBC);
  static const Color channelNoonFood = Color(0xFFF59E0B);
  static const Color channelCarDelivery = Color(0xFF8B5CF6);  // Purple
  static const Color channelPhone = Color(0xFFEC4899);        // Pink
  static const Color channelWebhook = Color(0xFF06B6D4);      // Cyan

  // Table status colors
  static const Color tableAvailable = Color(0xFF10B981);
  static const Color tableOccupied = Color(0xFFEF4444);
  static const Color tableReserved = Color(0xFF3B82F6);
  static const Color tableCleaning = Color(0xFFF59E0B);

  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        surface: surface,
        error: danger,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.white,
      ),
      scaffoldBackgroundColor: background,
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.06), width: 1),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: 0.3,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        surfaceTintColor: Colors.transparent,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surfaceVariant,
        selectedIconTheme: const IconThemeData(color: Colors.white, size: 22),
        unselectedIconTheme: IconThemeData(color: Colors.white54, size: 22),
        selectedLabelTextStyle: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w600, fontSize: 11),
        unselectedLabelTextStyle:
            TextStyle(color: Colors.white54, fontSize: 11),
        indicatorColor: primary.withValues(alpha: 0.25),
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white70,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        labelStyle: TextStyle(color: Colors.white54),
        hintStyle: TextStyle(color: Colors.white38),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      dividerTheme:
          DividerThemeData(color: Colors.white.withValues(alpha: 0.08), thickness: 1),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: primary.withValues(alpha: 0.3),
        labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
    );
  }

  static Color tableStatusColor(String status) {
    switch (status) {
      case 'occupied':
        return tableOccupied;
      case 'reserved':
        return tableReserved;
      case 'cleaning':
        return tableCleaning;
      default:
        return tableAvailable;
    }
  }

  static String tableStatusLabel(String status) {
    switch (status) {
      case 'occupied':
        return 'Occupied';
      case 'reserved':
        return 'Reserved';
      case 'cleaning':
        return 'Cleaning';
      default:
        return 'Available';
    }
  }
}

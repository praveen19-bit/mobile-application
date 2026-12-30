import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  // Royal Blue & Obsidian Precision tokens (mapped from reference UI)
  static const Color royalNavy = Color(0xFF051636);
  static const Color royalBlue = Color(0xFF083276);
  static const Color royalGlow = Color(0xFF0F5EC4);
  static const Color obsidianDock = Color(0xFF0D0F14);

  // Kept existing token names for compatibility across screens
  static const Color amberDark = Color(0xFF3B82F6);
  static const Color amberLight = Color(0xFF0F5EC4);
  static const Color emeraldDark = Color(0xFF34D399);
  static const Color emeraldLight = Color(0xFF059669);
  static const Color brakeRed = Color(0xFFEF4444);

  // Dark surfaces (Midnight Royal)
  static const Color _obsidian = Color(0xFF051636);
  static const Color _graphite = Color(0xFF0A2454);
  static const Color _machinedSlate = Color(0xFF10326E);
  static const Color _gunmetal = Color(0xFF214A8F);

  // Light snow surfaces (Primary sheet & cards)
  static const Color _alabaster = Color(0xFFF3F4F6);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _silverTint = Color(0xFFF5F6F8);
  static const Color _anodizedBorder = Color(0xFFE5E7EB);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [royalNavy, royalBlue, royalGlow],
    stops: [0.0, 0.52, 1.0],
  );

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: royalGlow,
      brightness: Brightness.light,
    ).copyWith(
      primary: obsidianDock,
      onPrimary: Colors.white,
      secondary: royalGlow,
      onSecondary: Colors.white,
      tertiary: emeraldLight,
      error: brakeRed,
      surface: _white,
      surfaceContainerLowest: _white,
      surfaceContainerLow: _silverTint,
      surfaceContainer: const Color(0xFFEAEDF2),
      onSurface: obsidianDock,
      onSurfaceVariant: const Color(0xFF6B7280),
      outlineVariant: _anodizedBorder,
    );

    return _buildTheme(scheme, _alabaster, _white, _anodizedBorder);
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: royalGlow,
      brightness: Brightness.dark,
    ).copyWith(
      primary: Colors.white,
      onPrimary: royalNavy,
      secondary: const Color(0xFF60A5FA),
      onSecondary: royalNavy,
      tertiary: emeraldDark,
      error: const Color(0xFFF87171),
      surface: _graphite,
      surfaceContainerLowest: _obsidian,
      surfaceContainerLow: _machinedSlate,
      surfaceContainer: const Color(0xFF143E86),
      onSurface: const Color(0xFFF8FAFC),
      onSurfaceVariant: const Color(0xFFB3C7E6),
      outlineVariant: _gunmetal,
    );

    return _buildTheme(scheme, _obsidian, _graphite, _gunmetal);
  }

  static ThemeData _buildTheme(
    ColorScheme scheme,
    Color canvas,
    Color cardColor,
    Color outlineColor,
  ) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        iconTheme: IconThemeData(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: outlineColor, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outlineColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outlineColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardColor,
        selectedColor: scheme.primary.withValues(alpha: 0.16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: BorderSide(color: outlineColor),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: outlineColor),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: outlineColor)),
        ),
      ),
      dividerTheme: DividerThemeData(color: outlineColor, thickness: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: outlineColor),
        ),
      ),
    );
  }
}

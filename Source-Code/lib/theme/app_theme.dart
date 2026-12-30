import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  // Automotive cockpit accent tokens
  static const Color amberDark = Color(0xFFF59E0B);
  static const Color amberLight = Color(0xFFD97706);
  static const Color emeraldDark = Color(0xFF34D399);
  static const Color emeraldLight = Color(0xFF059669);
  static const Color brakeRed = Color(0xFFEF4444);

  // Dark cockpit surfaces (Obsidian & Graphite)
  static const Color _obsidian = Color(0xFF0B0D11);
  static const Color _graphite = Color(0xFF13171F);
  static const Color _machinedSlate = Color(0xFF1A202B);
  static const Color _gunmetal = Color(0xFF252C3A);

  // Light precision surfaces (Titanium & Alabaster)
  static const Color _alabaster = Color(0xFFF2F4F7);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _silverTint = Color(0xFFE9EDF3);
  static const Color _anodizedBorder = Color(0xFFDDE2EA);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: amberLight,
      brightness: Brightness.light,
    ).copyWith(
      primary: amberLight,
      onPrimary: Colors.white,
      secondary: emeraldLight,
      onSecondary: Colors.white,
      tertiary: const Color(0xFF3B82F6),
      error: brakeRed,
      surface: _white,
      surfaceContainerLowest: _white,
      surfaceContainerLow: _silverTint,
      surfaceContainer: const Color(0xFFE1E6EE),
      onSurface: const Color(0xFF0F131A),
      onSurfaceVariant: const Color(0xFF5B6472),
      outlineVariant: _anodizedBorder,
    );

    return _buildTheme(scheme, _alabaster, _white, _anodizedBorder);
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: amberDark,
      brightness: Brightness.dark,
    ).copyWith(
      primary: amberDark,
      onPrimary: const Color(0xFF1A1002),
      secondary: emeraldDark,
      onSecondary: const Color(0xFF042217),
      tertiary: const Color(0xFF60A5FA),
      error: const Color(0xFFF87171),
      surface: _graphite,
      surfaceContainerLowest: _obsidian,
      surfaceContainerLow: _machinedSlate,
      surfaceContainer: const Color(0xFF202735),
      onSurface: const Color(0xFFF3F5F8),
      onSurfaceVariant: const Color(0xFF8C96A6),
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

import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const Color terracotta = Color(0xFFB85D3B);
  static const Color sage = Color(0xFF4E6E58);
  static const Color ochre = Color(0xFFC58B2A);

  static const Color _lightCanvas = Color(0xFFFAF6F1);
  static const Color _lightCard = Color(0xFFFFFFFF);
  static const Color _lightOutline = Color(0xFFE7DDD2);

  static const Color _darkCanvas = Color(0xFF171310);
  static const Color _darkCard = Color(0xFF231D19);
  static const Color _darkOutline = Color(0xFF392F29);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: terracotta,
      brightness: Brightness.light,
    ).copyWith(
      primary: terracotta,
      onPrimary: Colors.white,
      secondary: sage,
      onSecondary: Colors.white,
      tertiary: ochre,
      surface: _lightCard,
      surfaceContainerLowest: _lightCard,
      surfaceContainerLow: const Color(0xFFF6F0E8),
      surfaceContainer: const Color(0xFFF0E8DE),
      outlineVariant: _lightOutline,
    );

    return _buildTheme(scheme, _lightCanvas, _lightCard, _lightOutline);
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: terracotta,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFFE18A69),
      onPrimary: const Color(0xFF2E1208),
      secondary: const Color(0xFF8AB096),
      onSecondary: const Color(0xFF102317),
      tertiary: const Color(0xFFE5B45B),
      surface: _darkCard,
      surfaceContainerLowest: const Color(0xFF1E1915),
      surfaceContainerLow: _darkCard,
      surfaceContainer: const Color(0xFF2B241F),
      outlineVariant: _darkOutline,
    );

    return _buildTheme(scheme, _darkCanvas, _darkCard, _darkOutline);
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
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          side: BorderSide(color: outlineColor),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: outlineColor),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerTheme: DividerThemeData(color: outlineColor, thickness: 1),
    );
  }
}

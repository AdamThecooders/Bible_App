import 'package:material_ui/material_ui.dart';

/// Unified minimalist 3+1 color palette used across the entire app:
/// 1. Main Neutral Canvas (off-white / white in light; charcoal / slate in dark)
/// 2. Main Neutral Ink (charcoal / muted gray in light; off-white / gray in dark)
/// 3. Main Primary Accent (calm blue — links, active controls, NT, checkmarks)
/// +1 Sub Accent (warm amber/bronze — highlights, bookmarks, OT)
class AppColors {
  AppColors._();

  // Light mode (3 main + 1 sub)
  static const Color lightCanvas = Color(0xFFF6F6F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFECEEF0);
  static const Color lightInk = Color(0xFF1A1C1E);
  static const Color lightInkMuted = Color(0xFF6B7280);
  static const Color lightDivider = Color(0xFFE6E8EC);

  static const Color lightPrimary = Color(0xFF1E6CE0);
  static const Color lightPrimarySoft = Color(0xFFE8F1FD);
  static const Color lightOnPrimarySoft = Color(0xFF124696);

  static const Color lightSub = Color(0xFF9A6B2F);
  static const Color lightSubSoft = Color(0xFFF5ECE0);
  static const Color lightOnSubSoft = Color(0xFF5C3D14);

  // Dark mode (same 3 main + 1 sub family)
  static const Color darkCanvas = Color(0xFF121316);
  static const Color darkSurface = Color(0xFF1B1D22);
  static const Color darkSurfaceMuted = Color(0xFF252830);
  static const Color darkInk = Color(0xFFF1F3F5);
  static const Color darkInkMuted = Color(0xFF9AA0A6);
  static const Color darkDivider = Color(0xFF2B2F38);

  static const Color darkPrimary = Color(0xFF6EA8FE);
  static const Color darkPrimarySoft = Color(0xFF1A2E4C);
  static const Color darkOnPrimarySoft = Color(0xFFD6E6FF);

  static const Color darkSub = Color(0xFFD8B27A);
  static const Color darkSubSoft = Color(0xFF352A1B);
  static const Color darkOnSubSoft = Color(0xFFF5DFC0);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.lightPrimarySoft,
      onPrimaryContainer: AppColors.lightOnPrimarySoft,
      secondary: AppColors.lightSub,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.lightSubSoft,
      onSecondaryContainer: AppColors.lightOnSubSoft,
      tertiary: AppColors.lightSub,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.lightSubSoft,
      onTertiaryContainer: AppColors.lightOnSubSoft,
      error: Color(0xFFC62828),
      onError: Colors.white,
      errorContainer: Color(0xFFFDEAEA),
      onErrorContainer: Color(0xFF7F1D1D),
      surface: AppColors.lightCanvas,
      onSurface: AppColors.lightInk,
      onSurfaceVariant: AppColors.lightInkMuted,
      surfaceContainerLowest: AppColors.lightSurface,
      surfaceContainerLow: AppColors.lightSurface,
      surfaceContainer: AppColors.lightSurface,
      surfaceContainerHigh: AppColors.lightSurfaceMuted,
      surfaceContainerHighest: AppColors.lightSurfaceMuted,
      outline: Color(0xFFD0D5DD),
      outlineVariant: AppColors.lightDivider,
    );

    return _buildTheme(
      scheme: scheme,
      canvas: AppColors.lightCanvas,
      cardColor: AppColors.lightSurface,
      mutedFill: AppColors.lightSurfaceMuted,
      dividerColor: AppColors.lightDivider,
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkPrimary,
      onPrimary: Color(0xFF0A1D3B),
      primaryContainer: AppColors.darkPrimarySoft,
      onPrimaryContainer: AppColors.darkOnPrimarySoft,
      secondary: AppColors.darkSub,
      onSecondary: Color(0xFF281C0B),
      secondaryContainer: AppColors.darkSubSoft,
      onSecondaryContainer: AppColors.darkOnSubSoft,
      tertiary: AppColors.darkSub,
      onTertiary: Color(0xFF281C0B),
      tertiaryContainer: AppColors.darkSubSoft,
      onTertiaryContainer: AppColors.darkOnSubSoft,
      error: Color(0xFFF28B82),
      onError: Color(0xFF3E0F0D),
      errorContainer: Color(0xFF4A1919),
      onErrorContainer: Color(0xFFFAD2CF),
      surface: AppColors.darkCanvas,
      onSurface: AppColors.darkInk,
      onSurfaceVariant: AppColors.darkInkMuted,
      surfaceContainerLowest: AppColors.darkSurface,
      surfaceContainerLow: AppColors.darkSurface,
      surfaceContainer: AppColors.darkSurface,
      surfaceContainerHigh: AppColors.darkSurfaceMuted,
      surfaceContainerHighest: AppColors.darkSurfaceMuted,
      outline: Color(0xFF3E4451),
      outlineVariant: AppColors.darkDivider,
    );

    return _buildTheme(
      scheme: scheme,
      canvas: AppColors.darkCanvas,
      cardColor: AppColors.darkSurface,
      mutedFill: AppColors.darkSurfaceMuted,
      dividerColor: AppColors.darkDivider,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color canvas,
    required Color cardColor,
    required Color mutedFill,
    required Color dividerColor,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      dividerColor: dividerColor,
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
      chipTheme: ChipThemeData(
        backgroundColor: cardColor,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: dividerColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: mutedFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.4),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
    );
  }
}

/// Consistent OT/NT palette mapped directly onto the app's 3+1 color system:
/// - New Testament -> Primary Accent (calm blue)
/// - Old Testament -> Sub Accent (warm amber/bronze)
class TestamentPalette {
  const TestamentPalette({
    required this.accent,
    required this.container,
    required this.onContainer,
  });

  final Color accent;
  final Color container;
  final Color onContainer;

  static TestamentPalette of(
    BuildContext context, {
    required bool isNewTestament,
  }) {
    final scheme = Theme.of(context).colorScheme;
    if (isNewTestament) {
      return TestamentPalette(
        accent: scheme.primary,
        container: scheme.primaryContainer,
        onContainer: scheme.onPrimaryContainer,
      );
    }
    return TestamentPalette(
      accent: scheme.secondary,
      container: scheme.secondaryContainer,
      onContainer: scheme.onSecondaryContainer,
    );
  }

  static TestamentPalette forTestamentCode(
    BuildContext context,
    String testament,
  ) =>
      of(context, isNewTestament: testament.toUpperCase() == 'NT');

  static TestamentPalette forBookId(BuildContext context, int bookId) =>
      of(context, isNewTestament: bookId >= 40);
}

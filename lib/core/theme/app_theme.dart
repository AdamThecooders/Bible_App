import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme._();

  static const Color _seedLight = Color(0xFF4A3F35);
  static const Color _seedDark = Color(0xFFD7B98E);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seedLight,
      brightness: Brightness.light,
      surface: const Color(0xFFFAF7F2),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFFAF7F2),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFFFAF7F2),
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seedDark,
      brightness: Brightness.dark,
      surface: const Color(0xFF141311),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF141311),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF141311),
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1E1C19),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.35)),
        ),
      ),
    );
  }
}

/// Distinct visual color palette separating Old Testament (warm parchment bronze)
/// from New Testament (rich deep teal) across Reader, Search, Picker, and Notes.
class TestamentPalette {
  const TestamentPalette({
    required this.accent,
    required this.container,
    required this.onContainer,
  });

  final Color accent;
  final Color container;
  final Color onContainer;

  static TestamentPalette of(BuildContext context, {required bool isNewTestament}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isNewTestament) {
      return isDark
          ? const TestamentPalette(
              accent: Color(0xFF64D2CB),
              container: Color(0xFF163D3B),
              onContainer: Color(0xFFA7EFEA),
            )
          : const TestamentPalette(
              accent: Color(0xFF0D6E6E),
              container: Color(0xFFD5F0EC),
              onContainer: Color(0xFF074646),
            );
    }
    return isDark
        ? const TestamentPalette(
            accent: Color(0xFFE5BE7C),
            container: Color(0xFF3C2F1E),
            onContainer: Color(0xFFF4D9A6),
          )
        : const TestamentPalette(
            accent: Color(0xFF8A5A1E),
            container: Color(0xFFEFE3D0),
            onContainer: Color(0xFF5B3910),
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

import 'package:material_ui/material_ui.dart';

/// Shared responsive breakpoints and sizing helpers so EBible adapts cleanly
/// from compact 320dp phones to large phones, foldables, and tablets.
class ResponsiveLayout {
  ResponsiveLayout._();

  static const double compactWidth = 360;
  static const double tabletWidth = 600;
  static const double maxContentWidth = 720;

  static int gridColumnsForWidth(
    double width, {
    double minTileWidth = 60,
    int minCount = 4,
    int maxCount = 8,
  }) {
    if (width <= 0) return minCount;
    return (width / minTileWidth).floor().clamp(minCount, maxCount);
  }
}

extension ResponsiveContext on BuildContext {
  Size get viewportSize => MediaQuery.sizeOf(this);
  double get screenWidth => viewportSize.width;
  double get screenHeight => viewportSize.height;

  bool get isCompactPhone => screenWidth < ResponsiveLayout.compactWidth;
  bool get isTablet => screenWidth >= ResponsiveLayout.tabletWidth;

  double get pagePadding => isCompactPhone ? 12 : (isTablet ? 24 : 16);
  double get readerHorizontalPadding =>
      isCompactPhone ? 12 : (isTablet ? 28 : 18);

  /// Subtle scale factor for spacing/controls across phone widths.
  double get uiScale => (screenWidth / 390.0).clamp(0.88, 1.15);

  /// Responsive Bible text size multiplier so reading feels balanced on very small
  /// and large screens while still respecting the user's chosen font size.
  double scaledReaderFontSize(double baseFontSize) {
    if (isCompactPhone) return (baseFontSize * 0.94).clamp(13.0, 28.0);
    if (isTablet) return (baseFontSize * 1.06).clamp(14.0, 30.0);
    return baseFontSize;
  }
}

/// Constrains wide tablet/landscape screens to a comfortable centered column
/// while using the full width on phones.
class AdaptiveContent extends StatelessWidget {
  const AdaptiveContent({
    super.key,
    required this.child,
    this.maxWidth = ResponsiveLayout.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1.0,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

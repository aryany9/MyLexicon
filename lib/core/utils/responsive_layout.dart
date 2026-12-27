import 'package:material_ui/material_ui.dart';

/// Material 3 window size classes used for adaptive tablet and desktop layouts.
enum WindowSizeClass {
  /// Phones and narrow windows (< 600 logical pixels).
  compact,

  /// Tablets, foldables, and medium desktop windows (600–1023 logical pixels).
  medium,

  /// Large tablets in landscape and desktop windows (>= 1024 logical pixels).
  expanded,
}

/// Shared breakpoints and sizing helpers for responsive layouts across the app.
class ResponsiveLayout {
  const ResponsiveLayout._();

  static const double mediumBreakpoint = 600.0;
  static const double expandedBreakpoint = 1024.0;

  static const double maxDashboardWidth = 1160.0;
  static const double maxListWidth = 1120.0;
  static const double maxSearchWidth = 980.0;
  static const double maxReadingWidth = 820.0;
  static const double maxSettingsWidth = 760.0;
  static const double maxFormWidth = 720.0;

  static WindowSizeClass sizeClassForWidth(double width) {
    if (width >= expandedBreakpoint) return WindowSizeClass.expanded;
    if (width >= mediumBreakpoint) return WindowSizeClass.medium;
    return WindowSizeClass.compact;
  }

  static WindowSizeClass sizeClassOf(BuildContext context) {
    return sizeClassForWidth(MediaQuery.sizeOf(context).width);
  }

  static bool isCompact(BuildContext context) =>
      sizeClassOf(context) == WindowSizeClass.compact;

  static bool isMedium(BuildContext context) =>
      sizeClassOf(context) == WindowSizeClass.medium;

  static bool isExpanded(BuildContext context) =>
      sizeClassOf(context) == WindowSizeClass.expanded;

  /// Returns true when the app should render a side [NavigationRail] instead of
  /// a bottom [NavigationBar].
  static bool useSideNav(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= mediumBreakpoint;

  /// Computes an appropriate number of grid columns for the available [width].
  static int gridColumnsForWidth(
    double width, {
    double minTileWidth = 340.0,
    int maxColumns = 3,
  }) {
    if (width <= 0) return 1;
    final raw = (width / minTileWidth).floor();
    return raw.clamp(1, maxColumns);
  }

  /// Horizontal page padding scaled smoothly for compact vs wider screens.
  static double pagePaddingOf(BuildContext context) {
    switch (sizeClassOf(context)) {
      case WindowSizeClass.compact:
        return 16.0;
      case WindowSizeClass.medium:
        return 24.0;
      case WindowSizeClass.expanded:
        return 32.0;
    }
  }
}

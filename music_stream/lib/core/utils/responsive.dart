import 'package:flutter/widgets.dart';

/// Breakpoint helper for adaptive layouts (phone / tablet / desktop).
enum DeviceType { mobile, tablet, desktop }

class Responsive {
  Responsive._();

  static const double tabletBreakpoint = 600;
  static const double desktopBreakpoint = 1100;

  static DeviceType of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= desktopBreakpoint) return DeviceType.desktop;
    if (width >= tabletBreakpoint) return DeviceType.tablet;
    return DeviceType.mobile;
  }

  static bool isMobile(BuildContext c) => of(c) == DeviceType.mobile;
  static bool isTablet(BuildContext c) => of(c) == DeviceType.tablet;
  static bool isDesktop(BuildContext c) => of(c) == DeviceType.desktop;

  /// Number of grid columns for the current width.
  static int gridColumns(BuildContext context, {int mobile = 2}) {
    switch (of(context)) {
      case DeviceType.desktop:
        return mobile + 4;
      case DeviceType.tablet:
        return mobile + 2;
      case DeviceType.mobile:
        return mobile;
    }
  }

  /// Width for a horizontal-carousel card.
  static double carouselCardWidth(BuildContext context) {
    switch (of(context)) {
      case DeviceType.desktop:
        return 180;
      case DeviceType.tablet:
        return 170;
      case DeviceType.mobile:
        return 150;
    }
  }

  /// Max content width so desktop layouts don't stretch edge-to-edge.
  static double maxContentWidth(BuildContext context) =>
      isDesktop(context) ? 1400 : double.infinity;
}

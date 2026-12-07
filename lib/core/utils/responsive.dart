import 'package:flutter/material.dart';

/// Comprehensive responsive utility for Fit Log AI.
/// Provides screen breakpoint detection, adaptive value resolution,
/// and responsive layout containers for Mobile, Tablet, Desktop, and Web.
class Responsive {
  /// Breakpoint thresholds
  static const double kSmallMobileBreakpoint = 360.0;
  static const double kMobileBreakpoint = 700.0;
  static const double kTabletBreakpoint = 1100.0;
  static const double kDefaultMaxContentWidth = 1100.0;

  /// Check if the screen is compact/small mobile (e.g. iPhone SE, width < 360)
  static bool isSmallMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < kSmallMobileBreakpoint;

  /// Check if current screen is mobile (width < 700)
  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < kMobileBreakpoint;

  /// Check if current screen is tablet (700 <= width < 1100)
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= kMobileBreakpoint && width < kTabletBreakpoint;
  }

  /// Check if current screen is desktop/wide web (width >= 1100)
  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= kTabletBreakpoint;

  /// Check if screen is wide enough for split/rail layouts (width >= 700)
  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= kMobileBreakpoint;

  /// Get current screen width
  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  /// Get current screen height
  static double height(BuildContext context) => MediaQuery.sizeOf(context).height;

  /// Resolve a value adaptively based on active screen breakpoint
  static T value<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
    T? smallMobile,
  }) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < kSmallMobileBreakpoint && smallMobile != null) {
      return smallMobile;
    }
    if (w >= kTabletBreakpoint && desktop != null) {
      return desktop;
    }
    if (w >= kMobileBreakpoint && tablet != null) {
      return tablet;
    }
    return mobile;
  }

  /// Adaptive horizontal padding for screen content
  static double horizontalPadding(BuildContext context) {
    return value<double>(
      context,
      smallMobile: 12.0,
      mobile: 16.0,
      tablet: 24.0,
      desktop: 32.0,
    );
  }

  /// Responsive grid columns counter
  static int gridColumns(
    BuildContext context, {
    int mobile = 1,
    int tablet = 2,
    int desktop = 3,
    int? wideDesktop,
  }) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 1400 && wideDesktop != null) return wideDesktop;
    if (w >= kTabletBreakpoint) return desktop;
    if (w >= kMobileBreakpoint) return tablet;
    return mobile;
  }
}

/// A container widget that constrains content to a readable maximum width
/// and centers it horizontally on large displays (tablets, foldables, laptops, monitors).
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;
  final AlignmentGeometry alignment;
  final double? heightFactor;

  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = Responsive.kDefaultMaxContentWidth,
    this.padding,
    this.alignment = Alignment.topCenter,
    this.heightFactor,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = child;

    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    return Align(
      alignment: alignment,
      heightFactor: heightFactor,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: content,
      ),
    );
  }
}


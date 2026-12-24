import 'package:flutter/material.dart';

class ResponsiveUtils {
  /// Get responsive max width for cards/forms
  static double getCardMaxWidth(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    if (screenWidth < 400) {
      return screenWidth - 32; // Mobile small
    } else if (screenWidth < 600) {
      return screenWidth - 32; // Mobile medium
    } else if (screenWidth < 1200) {
      return 500; // Tablet
    } else {
      return 600; // Desktop
    }
  }

  /// Get responsive padding
  static EdgeInsets getResponsivePadding(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    if (screenWidth < 400) {
      return const EdgeInsets.symmetric(horizontal: 12.0);
    } else if (screenWidth < 600) {
      return const EdgeInsets.symmetric(horizontal: 16.0);
    } else {
      return const EdgeInsets.symmetric(horizontal: 24.0);
    }
  }

  /// Get responsive font size
  static double getResponsiveFontSize(BuildContext context, double baseSize) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scaleFactor = (screenWidth / 400).clamp(0.8, 1.2);
    return baseSize * scaleFactor;
  }

  /// Check if device is in landscape
  static bool isLandscape(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.landscape;
  }

  /// Get responsive spacing
  static double getResponsiveSpacing(BuildContext context, double baseValue) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 400) {
      return baseValue * 0.75;
    } else if (screenWidth < 600) {
      return baseValue;
    } else {
      return baseValue * 1.25;
    }
  }
}

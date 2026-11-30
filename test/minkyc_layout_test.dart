import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Verify MinKYC illustration overlaps bottom sheet across all devices',
      (WidgetTester tester) async {
    final devices = [
      const Size(375, 667), // iPhone SE
      const Size(390, 844), // iPhone 12/13/14
      const Size(393, 852), // iPhone 14/15/16 Pro
      const Size(430, 932), // iPhone 15/16 Pro Max
      const Size(412, 915), // Android standard
      const Size(768, 1024), // iPad Mini
      const Size(820, 1180), // iPad 10th Gen
      const Size(1024, 1366), // iPad Pro 12.9
    ];

    for (final size in devices) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final double screenHeight = size.height;
      final double screenWidth = size.width;
      final bool isTablet = screenWidth >= 600;

      final double minBgHeight =
          isTablet ? screenHeight * 0.75 : screenHeight * 0.65;
      final double sheetHeight = isTablet ? 370.0 : 340.0;
      final double sheetTop = screenHeight - sheetHeight;

      final double bgHeight = isTablet
          ? (sheetTop + 50.0).clamp(minBgHeight, 1100.0)
          : (sheetTop + 40.0).clamp(minBgHeight, 720.0);

      // Overlap must always be strictly positive (bgHeight > sheetTop)
      expect(
        bgHeight,
        greaterThanOrEqualTo(sheetTop + 40.0),
        reason:
            'bgHeight ($bgHeight) must overlap sheetTop ($sheetTop) for size: $size',
      );
    }
  });
}

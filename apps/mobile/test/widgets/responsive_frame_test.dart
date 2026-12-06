import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_lawlingo_mobile/widgets/responsive_frame.dart';

void main() {
  group('ResponsiveFrame.layoutFor', () {
    test('laptop window keeps the 430 phone frame at scale 1', () {
      final l = ResponsiveFrame.layoutFor(const Size(1440, 900));
      expect(l.width, 430);
      expect(l.height, 900);
      expect(l.scale, 1.0);
    });
    test('iPad portrait fills the full height', () {
      final l = ResponsiveFrame.layoutFor(const Size(1024, 1366));
      expect(l.height * l.scale, closeTo(1366, 0.01));
      expect(l.width, 520);
      expect(l.width * l.scale, lessThanOrEqualTo(1024));
    });
    test('iPad landscape fills the full height and stays within the width', () {
      final l = ResponsiveFrame.layoutFor(const Size(1366, 1024));
      expect(l.height * l.scale, closeTo(1024, 0.01));
      expect(l.width * l.scale, lessThanOrEqualTo(1366));
    });
  });
}

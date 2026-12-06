import 'package:flutter_test/flutter_test.dart';
import 'package:open_lawlingo_mobile/core/brand.dart';

void main() {
  test('progress colour: brass at the start, green when full', () {
    expect(progressColor(0), Brand.brass);
    expect(progressColor(1), Brand.green);
    expect(progressColor(1.4), Brand.green);
    // half way is amber: more red than green, unlike the full colour
    final half = progressColor(0.5);
    expect((half.r * 255).round(), greaterThan((half.g * 255).round()));
    final full = progressColor(1);
    expect((full.g * 255).round(), greaterThan((full.r * 255).round()));
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:open_lawlingo_mobile/core/brand.dart';

void main() {
  test('Thai digits show as Arabic digits', () {
    expect(arabic('มาตรา ๒๑ อายุ ๒๐ ปี'), 'มาตรา 21 อายุ 20 ปี');
    expect(arabic('ม.๑๔๕๗ และ 1604'), 'ม.1457 และ 1604');
    expect(arabic('ไม่มีตัวเลข'), 'ไม่มีตัวเลข');
  });
}

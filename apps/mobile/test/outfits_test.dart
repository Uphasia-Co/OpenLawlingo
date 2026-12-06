import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_lawlingo_mobile/game/outfits.dart';
import 'package:open_lawlingo_mobile/services/progress_store.dart';
import 'package:open_lawlingo_mobile/widgets/monkey.dart';

void main() {
  test('wardrobe: the plain outfit is free and owned from the start', () {
    expect(outfitById('none').price, 0);
    expect(Progress().outfits, contains('none'));
    expect(Progress().outfit, 'none');
    expect(kOutfits.map((o) => o.id).toSet(), {'none', 'student', 'lanna', 'lanna_purple', 'suit', 'robe'});
  });

  test('outfits survive a save and load', () {
    final p = Progress()
      ..outfits.addAll({'lanna', 'suit'})
      ..outfit = 'lanna';
    final back = Progress.fromJson(p.toJson());
    expect(back.outfit, 'lanna');
    expect(back.outfits, {'none', 'lanna', 'suit'});
  });

  testWidgets('ลอว์ลิง paints in every outfit', (tester) async {
    for (final o in kOutfits) {
      await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: Center(child: LawlingMonkey(outfit: o.id, size: 120))));
      expect(find.byType(LawlingMonkey), findsOneWidget);
    }
  });
}

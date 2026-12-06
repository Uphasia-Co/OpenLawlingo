import 'package:flutter_test/flutter_test.dart';
import 'package:open_lawlingo_mobile/game/questions.dart';
import 'package:open_lawlingo_mobile/models/content.dart';
import 'package:open_lawlingo_mobile/services/ai/rule_grader.dart';

// Statute bodies as law.uphasia.com returns them, without the "มาตรา N" prefix.
const _texts = {
  '21': 'ผู้เยาว์จะทำนิติกรรมใด ๆ ต้องได้รับความยินยอมของผู้แทนโดยชอบธรรมก่อน การใด ๆ ที่ผู้เยาว์ได้ทำลงปราศจากความยินยอมเช่นว่านั้นเป็นโมฆียะ เว้นแต่จะบัญญัติไว้เป็นอย่างอื่น',
  '523': 'การให้นั้น ท่านว่าย่อมสมบูรณ์ต่อเมื่อส่งมอบทรัพย์สินที่ให้',
  '641': 'การให้ยืมใช้คงรูปนั้น ท่านว่าย่อมบริบูรณ์ต่อเมื่อส่งมอบทรัพย์สินซึ่งให้ยืม',
  '19': 'บุคคลย่อมพ้นจากภาวะผู้เยาว์และบรรลุนิติภาวะเมื่อมีอายุยี่สิบปีบริบูรณ์',
};

void main() {
  test('a pick that is the whole sentence is rejected (the empty "___" bug)', () {
    for (final t in _texts.values) {
      expect(RuleGrader.clozeOk(t, t), isFalse);
    }
  });

  test('the rule picker always leaves a readable question', () {
    for (final e in _texts.entries) {
      final pick = RuleGrader.pickBlank(e.value);
      expect(pick, isNotNull, reason: 'ม.${e.key}');
      expect(RuleGrader.clozeOk(e.value, pick!), isTrue, reason: 'ม.${e.key}: $pick');
      final shown = e.value.replaceFirst(pick, '___');
      expect(shown.replaceAll('___', '').trim().length, greaterThanOrEqualTo(15));
    }
  });

  test('fill-in cards with no sentence around the blank are never asked', () {
    expect(blankUsable(const LawCard(k: '1', core: 'x', blank: '___', blankAns: 'คำตอบ')), isFalse);
    expect(blankUsable(const LawCard(k: '1', core: 'x', blank: 'ผู้เยาว์ ___', blankAns: '')), isFalse);
    expect(
      blankUsable(const LawCard(
        k: '24',
        core: 'x',
        blank: 'ผู้เยาว์อาจทำการใด ๆ ได้ทั้งสิ้น ซึ่งเป็นการ ___ และเป็นการอันจำเป็นในการดำรงชีพตามสมควร',
        blankAns: 'สมแก่ฐานานุรูปแห่งตน',
      )),
      isTrue,
    );
  });
}

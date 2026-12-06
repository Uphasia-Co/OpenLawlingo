import 'package:flutter_test/flutter_test.dart';
import 'package:open_lawlingo_mobile/services/ai/rule_grader.dart';

void main() {
  test('sara am typed as nikhahit + sara aa grades the same', () {
    expect(RuleGrader.normalize('ทํา'), RuleGrader.normalize('ทำ'));
  });

  test('tone mark typed before the upper vowel grades the same', () {
    // ที่ : tho thahan + sara ii + mai ek, typed in the other order
    expect(RuleGrader.normalize('ท่ี'), RuleGrader.normalize('ที่'));
  });

  test('normal Thai text is unchanged apart from spacing', () {
    expect(RuleGrader.normalize('บรรลุ นิติภาวะ'), 'บรรลุนิติภาวะ');
  });
}

/// Public stub. The released app uses tuned Thai prompts that are not part of
/// this repository. These plain prompts keep the same output contract, so the
/// app works end to end; write your own to improve the results.
library;

import '../../models/content.dart';

class Prompts {
  Prompts._();

  /// Grade a typed recall answer. The reply must be two lines: VERDICT and WHY.
  static String grade(LawCard card, String answer) => '''
Grade a student's recall of Thai Civil and Commercial Code section ${card.k}.
Correct principle: ${card.core}
Student answer: $answer
Reply in exactly two lines:
VERDICT: correct or close or wrong
WHY: one short sentence in Thai
''';

  /// Explain why a section says what it says.
  static String explain(LawCard card) =>
      'Explain section ${card.k} of the Thai Civil and Commercial Code in at most 3 Thai sentences. '
      'Do not invent statute text. Principle: ${card.core}';

  /// Pick the phrase to blank out of a statute sentence (must be copied exactly).
  static String cloze(String sentence) =>
      'Copy, exactly as written, the most important 2-6 word phrase from this statute text. '
      'Reply with the phrase only. Text: $sentence';
}

/// Public stub. The released app adds hand-checked teaching notes here (chosen
/// wrong answers for fill-in questions, terms to tell apart, corrected ordering
/// questions). They are part of the private question bank, so this file only
/// keeps the types; the app falls back to its generic behaviour.
library;

class TermNote {
  final String term;
  final String meaning;
  final String ref;
  const TermNote(this.term, this.meaning, this.ref);
}

class CardNote {
  /// Wrong answers to offer in the fill-in question, instead of other cards' answers.
  final List<String> blankOptions;

  /// Terms explained after the fill-in question and on the statute sheet.
  final List<TermNote> terms;

  /// Replaces the card's "จุดหลอก" text everywhere: questions, AI prompts, rule explanations.
  final String? trap;

  const CardNote({this.blankOptions = const [], this.terms = const [], this.trap});
}

const Map<String, CardNote> kCardNotes = {};

/// A corrected ordering question: new steps and the note shown after answering.
class OrderNote {
  /// The prompt this applies to, so a changed question upstream is left alone.
  final String prompt;
  final List<String> steps;
  final String note;
  const OrderNote({required this.prompt, required this.steps, required this.note});
}

const Map<String, OrderNote> kOrderNotes = {};

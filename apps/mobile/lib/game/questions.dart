import 'dart:math';

import '../models/content.dart';
import 'card_notes.dart';

/// Dart port of buildQuestions / toChunks / scoring from law.uphasia.com
/// app/lawlingo/_game/Game.tsx (read for behaviour only, rewritten here).
///
/// Rules kept the same as the web game so a player gets the same lesson
/// shape on the phone: 5 hearts, 9 questions, XP = 10 + min(combo,5)*2,
/// level = floor(xp/200)+1. "recall" is new in the app: type the heart of
/// the section from memory, graded by the on-device AI.
const int kHearts = 5;
const int kPerLesson = 9;
const int kXpPerLevel = 200;

enum QKind { meaning, section, blank, scramble, match, order, recall }

class Pair {
  final String a; // "มาตรา 19"
  final String b; // heart of the section, cut short
  const Pair(this.a, this.b);
}

class Question {
  final QKind kind;
  final String prompt;
  final LawCard? card;
  final String? trap;
  final List<String> secs; // section numbers this question tests

  // choice questions
  final List<String> choices;
  final String? answer;

  // sequence questions (scramble, order)
  final List<String> parts;
  final List<String> answerSeq;

  // match
  final List<Pair> pairs;
  final List<String> right;

  const Question({
    required this.kind,
    required this.prompt,
    required this.secs,
    this.card,
    this.trap,
    this.choices = const [],
    this.answer,
    this.parts = const [],
    this.answerSeq = const [],
    this.pairs = const [],
    this.right = const [],
  });

  bool get isChoice => kind == QKind.meaning || kind == QKind.section || kind == QKind.blank;
  bool get isSequence => kind == QKind.scramble || kind == QKind.order;
}

List<T> shuffled<T>(Iterable<T> a, Random rng) {
  final c = [...a];
  for (var i = c.length - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final t = c[i];
    c[i] = c[j];
    c[j] = t;
  }
  return c;
}

/// Cut a section's heart into pieces for the scramble mode.
List<String> toChunks(String t) {
  if (t.contains(' · ')) {
    return t.split(' · ').map((x) => x.trim()).where((x) => x.isNotEmpty).take(6).toList();
  }
  final w = t.split(' ').where((x) => x.isNotEmpty).toList();
  if (w.isEmpty) return const [];
  final n = min(5, max(3, (w.length / 4).ceil()));
  final size = (w.length / n).ceil();
  final out = <String>[];
  for (var i = 0; i < w.length; i += size) {
    out.add(w.sublist(i, min(i + size, w.length)).join(' '));
  }
  return out;
}

/// Shorten the first " · " part of a heart to fit a match tile, cutting at a
/// word boundary (same rule as the web game).
/// The right-hand text of a match pair: the first clause of the section's core,
/// shown in full (never cut with "…": Ton, 29 Nov).
String matchLabel(String core) => core.split(' · ').first;

/// Build one lesson for [unit]. [all] is every card in the pack (distractor
/// pool). When [withRecall] is on, one meaning/section question is swapped for
/// a typed-recall question so the on-device AI has something to grade.
List<Question> buildQuestions(
  Unit unit,
  List<LawCard> all,
  List<OrderSet> orders, {
  Random? random,
  bool withRecall = false,
}) {
  final rng = random ?? Random();
  final cards = unit.cards;
  final out = <Question>[];
  List<LawCard> others(String k) => shuffled(all.where((c) => c.k != k), rng);

  if (cards.length >= 4) {
    final four = shuffled(cards, rng).take(4).toList();
    final pairs = four.map((c) => Pair('มาตรา ${c.k}', matchLabel(c.core))).toList();
    out.add(Question(
      kind: QKind.match,
      prompt: 'จับคู่มาตรากับหลักของมาตรานั้น',
      secs: four.map((c) => c.k).toList(),
      pairs: pairs,
      right: shuffled(pairs.map((p) => p.b), rng),
    ));
  }

  final inUnit = orders.where((o) => cards.any((c) => c.k == o.k));
  final ordList = shuffled(inUnit, rng);
  if (ordList.isNotEmpty) {
    final ord = ordList.first;
    out.add(Question(
      kind: QKind.order,
      prompt: ord.prompt,
      secs: [ord.k],
      parts: shuffled(ord.steps, rng),
      answerSeq: ord.steps,
      trap: '${ord.note ?? ''}${ord.fromText ? '' : ' · เป็นลำดับที่จัดให้ ไม่ใช่ลำดับในตัวบท'}',
    ));
  }

  const kinds = [QKind.meaning, QKind.section, QKind.blank, QKind.scramble];
  var ki = 0;
  for (final card in shuffled(cards, rng)) {
    if (out.length >= kPerLesson) break;
    for (var tries = 0; tries < 4; tries++) {
      final kind = kinds[(ki + tries) % kinds.length];
      if (kind == QKind.blank && !blankUsable(card)) continue;
      ki += tries + 1;

      if (kind == QKind.section) {
        out.add(Question(
          kind: kind,
          card: card,
          trap: card.trap,
          secs: [card.k],
          prompt: card.core,
          answer: 'มาตรา ${card.k}',
          choices: shuffled(['มาตรา ${card.k}', ...others(card.k).take(3).map((c) => 'มาตรา ${c.k}')], rng),
        ));
      } else if (kind == QKind.blank && blankUsable(card)) {
        out.add(Question(
          kind: kind,
          card: card,
          trap: card.trap,
          secs: [card.k],
          prompt: card.blank!,
          answer: card.blankAns,
          choices: shuffled(
            [
              card.blankAns!,
              ...(kCardNotes[card.k]?.blankOptions.isNotEmpty ?? false)
                  ? kCardNotes[card.k]!.blankOptions.take(3)
                  : others(card.k).where((c) => c.blankAns != null).take(3).map((c) => c.blankAns!),
            ],
            rng,
          ),
        ));
      } else if (kind == QKind.scramble) {
        final parts = toChunks(card.core);
        if (parts.length < 3) continue;
        out.add(Question(
          kind: kind,
          card: card,
          trap: card.trap,
          secs: [card.k],
          prompt: 'เรียงหลักของมาตรา ${card.k} ให้ถูกลำดับ',
          parts: shuffled(parts, rng),
          answerSeq: parts,
        ));
      } else {
        out.add(Question(
          kind: QKind.meaning,
          card: card,
          trap: card.trap,
          secs: [card.k],
          prompt: 'มาตรา ${card.k} วางหลักว่าอย่างไร',
          answer: card.core,
          choices: shuffled([card.core, ...others(card.k).take(3).map((c) => c.core)], rng),
        ));
      }
      break;
    }
  }

  var lesson = shuffled(out, rng).take(kPerLesson).toList();
  if (withRecall) {
    final i = lesson.indexWhere((q) => q.kind == QKind.meaning || q.kind == QKind.section);
    if (i >= 0) lesson[i] = recallQuestion(lesson[i].card!);
  }
  return lesson;
}

/// Type the heart of a section from memory. Graded by the AI router.
Question recallQuestion(LawCard card) => Question(
      kind: QKind.recall,
      card: card,
      trap: card.trap,
      secs: [card.k],
      prompt: 'พิมพ์หลักของมาตรา ${card.k} จากความจำ',
      answer: card.core,
    );

/// A review lesson made from the sections the player gets wrong most.
List<Question> buildReview(List<LawCard> weak, List<LawCard> all, {Random? random, bool withRecall = true}) {
  final unit = Unit(id: 'review', title: 'ทบทวนจุดอ่อน', tone: 6, cards: weak);
  return buildQuestions(unit, all, const [], random: random, withRecall: withRecall);
}

bool sameSequence(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// A fill-in card needs an answer and a real sentence around the blank,
/// never a prompt that is only "___".
bool blankUsable(LawCard c) =>
    c.blank != null &&
    c.blankAns != null &&
    c.blankAns!.trim().isNotEmpty &&
    c.blank!.contains('___') &&
    c.blank!.replaceAll('___', '').replaceAll(RegExp(r'\s+'), '').length >= 10;

/// XP for a correct answer at combo [combo] (combo already incremented).
int xpFor(int combo) => 10 + min(combo, 5) * 2;

int levelOf(int xp) => xp ~/ kXpPerLevel + 1;

double levelProgress(int xp) => (xp % kXpPerLevel) / kXpPerLevel;

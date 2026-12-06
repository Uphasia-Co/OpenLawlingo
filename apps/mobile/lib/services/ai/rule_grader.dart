import 'dart:math';

import '../../models/content.dart';

enum Verdict { correct, close, wrong }

/// Deterministic Thai grading: the last fallback, and the guard that keeps the
/// AI graders honest (an AI "correct" on an answer that misses the key phrase
/// entirely is downgraded to "close").
class RuleGrader {
  static const _thaiDigits = '๐๑๒๓๔๕๖๗๘๙';

  static String normalize(String s) {
    // Same-looking Thai spelled two ways: นิคหิต + า is ำ, and a tone mark typed
    // before an upper vowel (่ี) is the same as after it (ี่).
    s = s
        .replaceAll('\u0E4D\u0E32', '\u0E33')
        .replaceAllMapped(RegExp('([\u0E48-\u0E4B])([\u0E31\u0E34-\u0E37\u0E47])'), (m) => '${m[2]}${m[1]}');
    final b = StringBuffer();
    for (final r in s.runes) {
      final ch = String.fromCharCode(r);
      final d = _thaiDigits.indexOf(ch);
      if (d >= 0) {
        b.write(d);
      } else if (RegExp(r'[\s·,.()\-–—"“”:;!?/→]').hasMatch(ch)) {
        continue;
      } else {
        b.write(ch.toLowerCase());
      }
    }
    return b.toString().replaceAll('ๆ', '');
  }

  static Set<String> _bigrams(String s) {
    final out = <String>{};
    for (var i = 0; i < s.length - 1; i++) {
      out.add(s.substring(i, i + 2));
    }
    return out;
  }

  /// Dice similarity of character bigrams, 0..1.
  static double similarity(String a, String b) {
    final x = _bigrams(normalize(a)), y = _bigrams(normalize(b));
    if (x.isEmpty || y.isEmpty) return 0;
    final common = x.intersection(y).length;
    return 2 * common / (x.length + y.length);
  }

  /// Share of the key phrase's parts that appear in the answer, 0..1.
  /// Returns null when the card has no key phrase.
  static double? keyCoverage(LawCard card, String answer) {
    final key = card.key;
    if (key == null || key.trim().isEmpty) return null;
    final parts = key
        .split(RegExp(r'→|และ|·|,|ไม่ใช่'))
        .map(normalize)
        .where((p) => p.length >= 2)
        .toList();
    if (parts.isEmpty) return null;
    final a = normalize(answer);
    final hit = parts.where(a.contains).length;
    return hit / parts.length;
  }

  static ({Verdict verdict, String why}) grade(LawCard card, String answer) {
    if (normalize(answer).length < 4) {
      return (verdict: Verdict.wrong, why: 'คำตอบสั้นเกินไป ลองพิมพ์หลักของมาตราให้ครบ');
    }
    final sim = similarity(answer, card.core);
    final cov = keyCoverage(card, answer);
    final keyOk = cov == null ? sim >= 0.45 : cov >= 0.99;
    final keyPart = cov != null && cov > 0;
    if (keyOk && sim >= 0.3) {
      return (verdict: Verdict.correct, why: 'ครบคำสำคัญ${card.key != null ? ' "${card.key}"' : ''}');
    }
    if (keyPart || sim >= 0.3) {
      return (
        verdict: Verdict.close,
        why: card.key != null ? 'ใกล้แล้ว แต่ต้องมีคำสำคัญ "${card.key}" ให้ครบ' : 'ใกล้แล้ว แต่ยังไม่ครบหลักของมาตรา',
      );
    }
    return (verdict: Verdict.wrong, why: 'ยังไม่ตรงหลักของมาตรา ${card.k}');
  }

  /// Pick a blank for a statute sentence without AI: the longest run of words
  /// that is also in the card's key phrase, else a middle phrase.
  /// Legal terms worth hiding, most specific first when several appear.
  static const _keyTerms = [
    'คนเสมือนไร้ความสามารถ', 'คนไร้ความสามารถ', 'ผู้แทนโดยชอบธรรม', 'ยี่สิบปีบริบูรณ์', 'บรรลุนิติภาวะ',
    'ลายมือชื่อ', 'ความยินยอม', 'สองพันบาท', 'จดทะเบียน', 'ผู้อนุบาล', 'ผู้พิทักษ์', 'ทรัพย์สิน', 'สัตยาบัน',
    'อายุความ', 'บริบูรณ์', 'สมบูรณ์', 'บอกล้าง', 'โมฆียะ', 'ผู้เยาว์', 'หนังสือ', 'ส่งมอบ', 'ทายาท', 'พยาน', 'โมฆะ',
  ];

  /// A phrase to hide from [sentence] for a fill-in card. Thai statute text has
  /// few spaces, so the longest space-separated "word" can be most of the
  /// sentence: prefer a known legal term, else a short chunk; null if nothing fits.
  static String? pickBlank(String sentence, {Random? random}) {
    final terms = _keyTerms.where(sentence.contains).toList()..sort((a, b) => b.length.compareTo(a.length));
    for (final t in terms) {
      if (clozeOk(sentence, t)) return t;
    }
    final chunks = sentence.split(' ').map((w) => w.trim()).where((w) => clozeOk(sentence, w)).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return chunks.isEmpty ? null : chunks.first;
  }

  /// A fill-in card is fair only if the hidden phrase is short and enough of
  /// the sentence stays visible to read as a question.
  static bool clozeOk(String sentence, String pick) {
    final p = pick.trim();
    if (p.length < 2 || p.length > 40 || !sentence.contains(p)) return false;
    if (p.length > sentence.length * 0.45) return false;
    final rest = sentence.replaceFirst(p, '').replaceAll(RegExp(r'\s+'), '');
    return rest.length >= 15;
  }
}

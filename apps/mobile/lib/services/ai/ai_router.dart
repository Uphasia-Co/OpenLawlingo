import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_config.dart';
import '../../config/supabase_config.dart';
import '../../core/app_log.dart';
import '../../models/content.dart';
import 'gemma_service.dart';
import 'prompts.dart';
import 'rule_grader.dart';

/// Who produced an AI result. Shown as a badge so the demo is honest about
/// what is real AI output and what is a rule.
enum AiSource { device, cloud, cache, rule }

extension AiSourceLabel on AiSource {
  String get label => switch (this) {
        AiSource.device => 'AI บนเครื่อง · Gemma 4',
        AiSource.cloud => 'AI คลาวด์ · Claude',
        AiSource.cache => 'Claude · แคช ฿0',
        AiSource.rule => 'กฎตรวจคำ',
      };
}

class GradeResult {
  final Verdict verdict;
  final String why;
  final AiSource source;
  final int ms;
  const GradeResult(this.verdict, this.why, this.source, this.ms);
}

class ExplainResult {
  final String text;
  final AiSource source;
  const ExplainResult(this.text, this.source);
}

/// The ฿100 rule in code: try the phone first (free), then Claude through the
/// Supabase function (cached and capped), then plain rules.
class AiRouter {
  final GemmaService gemma;
  AiRouter({GemmaService? gemma}) : gemma = gemma ?? GemmaService();

  SupabaseClient? get _db => SupabaseConfig.isConfigured ? Supabase.instance.client : null;
  bool get _signedIn => _db?.auth.currentSession != null;

  static String gradePrompt(LawCard card, String answer) => Prompts.grade(card, answer);

  static ({Verdict verdict, String why})? parseGrade(String? raw) {
    if (raw == null) return null;
    final v = RegExp(r'VERDICT\s*:\s*(correct|close|wrong)', caseSensitive: false).firstMatch(raw);
    if (v == null) return null;
    final w = RegExp(r'WHY\s*:\s*(.+)', caseSensitive: false).firstMatch(raw);
    final verdict = switch (v.group(1)!.toLowerCase()) {
      'correct' => Verdict.correct,
      'close' => Verdict.close,
      _ => Verdict.wrong,
    };
    return (verdict: verdict, why: (w?.group(1) ?? '').trim());
  }

  /// A model may be generous; never accept "correct" for an answer that has
  /// none of the key phrase and little overlap with the section.
  static Verdict guard(LawCard card, String answer, Verdict v) {
    if (v != Verdict.correct) return v;
    final cov = RuleGrader.keyCoverage(card, answer);
    final sim = RuleGrader.similarity(answer, card.core);
    if ((cov != null && cov == 0) && sim < 0.35) return Verdict.close;
    if (cov == null && sim < 0.2) return Verdict.close;
    return v;
  }

  Future<GradeResult> grade(LawCard card, String answer) async {
    final t = Stopwatch()..start();
    if (gemma.ready) {
      final g = parseGrade(await gemma.ask(gradePrompt(card, answer)));
      if (g != null) {
        return GradeResult(guard(card, answer, g.verdict), g.why, AiSource.device, t.elapsedMilliseconds);
      }
    }
    final cloud = await _cloud({'mode': 'grade', ..._cardJson(card), 'answer': answer});
    if (cloud != null && cloud['verdict'] != null) {
      final g = parseGrade('VERDICT: ${cloud['verdict']}\nWHY: ${cloud['why'] ?? ''}');
      if (g != null) {
        return GradeResult(guard(card, answer, g.verdict), g.why, AiSource.cloud, t.elapsedMilliseconds);
      }
    }
    final r = RuleGrader.grade(card, answer);
    return GradeResult(r.verdict, r.why, AiSource.rule, t.elapsedMilliseconds);
  }

  /// Why the right answer is right. Shared cache first (one Claude call per
  /// section ever), then the phone, then the card's own trap note.
  Future<ExplainResult> explain(LawCard card, {String? statute}) async {
    final cloud = await _cloud({'mode': 'explain', ..._cardJson(card), 'statute': ?statute});
    if (cloud != null && (cloud['text'] as String?)?.isNotEmpty == true) {
      return ExplainResult(plain(cloud['text'] as String), cloud['cached'] == true ? AiSource.cache : AiSource.cloud);
    }
    if (gemma.ready) {
      final out = await gemma.ask(Prompts.explain(card));
      if (out != null && out.isNotEmpty) return ExplainResult(plain(out), AiSource.device);
    }
    return ExplainResult(card.trap ?? card.core, AiSource.rule);
  }

  /// The coach's own action: turn a real statute sentence into a new fill-in
  /// card. The blank must be an exact substring of the statute text, so the
  /// AI can choose *what* to hide but can never invent law.
  Future<({String blank, String answer, AiSource source})?> makeCloze(String k, String statuteText) async {
    final body = statuteText.replaceFirst(RegExp(r'^มาตรา\s*[๐-๙0-9/]+\s*'), '').trim();
    if (body.length < 20) return null;
    // Long sections: stop at a word break near 220 characters, never mid-word.
    final cut = body.length > 220 ? body.lastIndexOf(' ', 220) : -1;
    final sentence = body.length <= 220 ? body : body.substring(0, cut > 120 ? cut : 220);
    String? pick;
    var source = AiSource.rule;
    if (gemma.ready) {
      final raw = await gemma.ask(Prompts.cloze(sentence));
      final p = raw?.split('\n').first.replaceAll(RegExp(r'^["“”\s]+|["“”\s]+$'), '');
      // The model sometimes returns the whole sentence; that would leave only "___".
      if (p != null && RuleGrader.clozeOk(sentence, p)) {
        pick = p;
        source = AiSource.device;
      }
    }
    pick ??= RuleGrader.pickBlank(sentence);
    if (pick == null || !RuleGrader.clozeOk(sentence, pick)) return null;
    return (blank: sentence.replaceFirst(pick, '___'), answer: pick, source: source);
  }

  /// Models sometimes answer in markdown; the app shows plain text.
  static String plain(String s) => s
      .replaceAll('**', '')
      .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '• ')
      .trim();

  Map<String, dynamic> _cardJson(LawCard c) =>
      {'section': c.k, 'core': c.core, if (c.key != null) 'key': c.key, if (c.trap != null) 'trap': c.trap};

  Future<Map<String, dynamic>?> _cloud(Map<String, dynamic> body) async {
    final db = _db;
    if (db == null || !_signedIn) return null;
    try {
      final res = await db.functions
          .invoke(AppConfig.explainFunction, body: body)
          .timeout(const Duration(seconds: 20));
      final data = res.data;
      if (data is Map) return Map<String, dynamic>.from(data);
    } catch (e) {
      appLog('explain function failed: $e');
    }
    return null;
  }
}

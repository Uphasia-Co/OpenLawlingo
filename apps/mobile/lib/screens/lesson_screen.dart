import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../game/card_notes.dart';
import '../game/mechanics.dart';
import '../game/questions.dart';
import '../models/content.dart';
import '../providers/app_provider.dart';
import '../services/ai/ai_router.dart';
import '../services/ai/rule_grader.dart';
import '../services/sfx.dart';
import '../widgets/pressable.dart';
import '../widgets/term_notes.dart';
import 'statute_sheet.dart';
import '../widgets/monkey.dart';

enum _Phase { idle, right, close, wrong }

class LessonScreen extends StatefulWidget {
  final String unitId;
  final int node; // path node played: 0, 1 = lessons, 2 = unit review; -1 = coach review
  const LessonScreen({super.key, required this.unitId, this.node = -1});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final Sfx _sfx = Sfx();
  final Stopwatch _clock = Stopwatch();
  List<Question> _qs = const [];
  bool _loading = true;
  String? _note;
  int _at = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _gained = 0;
  int _correct = 0;
  _Phase _phase = _Phase.idle;
  String? _over; // 'clear' | 'dead'
  LessonSummary? _summary;

  // per-question state
  String? _picked;
  final List<String> _seq = [];
  final Set<String> _matched = {};
  String? _selA;
  final _recall = TextEditingController();
  bool _grading = false;
  GradeResult? _grade;

  /// Coach review is practice: it costs no hearts and gives one back.
  bool get _practice => widget.unitId == 'review';
  Question get _q => _qs[_at];

  @override
  void initState() {
    super.initState();
    _recall.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _build());
  }

  @override
  void dispose() {
    _recall.dispose();
    super.dispose();
  }

  Future<void> _build() async {
    final app = context.read<AppProvider>();
    final pack = app.pack!;
    final all = pack.allCards;
    List<Question> qs;
    if (_practice) {
      final weak = app.reviewQueue.map(pack.card).whereType<LawCard>().toList();
      qs = buildReview(weak.isEmpty ? all.take(4).toList() : weak, all);
      // The coach's own move: new fill-in cards cut from the real statute text
      // of the two weakest sections (blank verified to be in the statute).
      var made = 0;
      for (final c in weak.take(2)) {
        final st = await app.statutes.get(pack.law, c.k);
        if (st == null) continue;
        final cz = await app.ai.makeCloze(c.k, st.text);
        if (cz == null) continue;
        final rng = Random();
        final distract = all.where((o) => o.k != c.k && o.blankAns != null).toList()..shuffle(rng);
        qs.insert(
          0,
          Question(
            kind: QKind.blank,
            card: c,
            trap: 'การ์ดนี้ ${cz.source.label} ตัดจากตัวบทจริง ม.${c.k}',
            secs: [c.k],
            prompt: cz.blank,
            answer: cz.answer,
            choices: shuffled([cz.answer, ...distract.take(3).map((o) => o.blankAns!)], rng),
          ),
        );
        made++;
      }
      if (made > 0) _note = 'โค้ชสร้างการ์ดใหม่ $made ใบจากตัวบทจริง';
      qs = qs.take(kPerLesson).toList();
    } else {
      final unit = pack.units.firstWhere((u) => u.id == widget.unitId, orElse: () => pack.units.first);
      qs = widget.node == kNodesPerUnit - 1
          ? buildReview(unit.cards, all)
          : buildQuestions(unit, all, pack.orders, withRecall: true);
    }
    if (!mounted) return;
    setState(() {
      _qs = qs;
      _loading = false;
    });
    _clock.start();
  }

  void _reset() {
    _picked = null;
    _seq.clear();
    _matched.clear();
    _selA = null;
    _recall.clear();
    _grade = null;
    _grading = false;
  }

  void _loseHeart() {
    if (!_practice) context.read<AppProvider>().loseHeart();
  }

  int get _hearts => _practice ? kMaxHearts : context.read<AppProvider>().hearts;

  void _score(_Phase p, {String? grader}) {
    final app = context.read<AppProvider>();
    app.recordAnswer(_q, p == _Phase.right, grader: grader);
    if (p == _Phase.wrong) _loseHeart();
    setState(() {
      _phase = p;
      if (p == _Phase.right) {
        _combo++;
        _correct++;
        _bestCombo = max(_bestCombo, _combo);
        _gained += xpFor(_combo);
        _sfx.correct();
      } else if (p == _Phase.close) {
        _combo = 0;
        _gained += 5;
        _sfx.wrong();
      } else {
        _combo = 0;
        _sfx.wrong();
      }
    });
  }

  /// Whether the bottom "check" button has something to check.
  bool get _canCheck => switch (_q.kind) {
        QKind.meaning || QKind.section || QKind.blank => _picked != null,
        QKind.scramble || QKind.order => _seq.length == _q.answerSeq.length,
        QKind.recall => _recall.text.trim().isNotEmpty && !_grading,
        QKind.match => false,
      };

  Future<void> _check() async {
    switch (_q.kind) {
      case QKind.meaning || QKind.section || QKind.blank:
        _score(_picked == _q.answer ? _Phase.right : _Phase.wrong);
      case QKind.scramble || QKind.order:
        _score(sameSequence(_seq, _q.answerSeq) ? _Phase.right : _Phase.wrong);
      case QKind.recall:
        setState(() => _grading = true);
        final g = await context.read<AppProvider>().ai.grade(_q.card!, _recall.text.trim());
        if (!mounted) return;
        _grade = g;
        _score(switch (g.verdict) { Verdict.correct => _Phase.right, Verdict.close => _Phase.close, Verdict.wrong => _Phase.wrong },
            grader: g.source.name);
      case QKind.match:
        break;
    }
  }

  Future<void> _next() async {
    final app = context.read<AppProvider>();
    if (_phase == _Phase.wrong && _hearts <= 0) {
      _clock.stop();
      await app.saveMemoryOnly();
      setState(() => _over = 'dead');
      return;
    }
    if (_at + 1 >= _qs.length) {
      _clock.stop();
      final summary = await app.finishLesson(unitId: widget.unitId, gained: _gained, bestCombo: _bestCombo, node: widget.node);
      _sfx.finish();
      setState(() {
        _summary = summary;
        _over = 'clear';
      });
      return;
    }
    setState(() {
      _at++;
      _phase = _Phase.idle;
      _reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppProvider>(); // hearts and coins can change mid-lesson
    if (!_practice && !_loading && _over == null && _at == 0 && _phase == _Phase.idle && _hearts <= 0) {
      return _outOfHearts();
    }
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('โค้ชกำลังจัดบทเรียน…'),
          ]),
        ),
      );
    }
    if (_over != null) return _result();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  if (_note != null && _at == 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Chip(avatar: const Icon(Icons.auto_awesome_rounded, size: 18, color: Brand.brass), label: Text(_note!)),
                    ),
                  if (_combo >= 3 && _phase == _Phase.idle)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('ตอบถูก $_combo ข้อติด',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.brass)),
                    ),
                  SectionLabel('ข้อ ${_at + 1} · ${_kindLabel(_q.kind)}'),
                  const SizedBox(height: 6),
                  Text(arabic(_q.prompt),
                      key: const Key('q-prompt'),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Brand.ink, height: 1.35)),
                  const SizedBox(height: 18),
                  ..._body(),
                ],
              ),
            ),
            if (_phase == _Phase.idle) _checkBar() else _feedback(),
          ],
        ),
      ),
    );
  }

  Widget _outOfHearts() {
    final app = context.read<AppProvider>();
    final next = app.nextHeartIn;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Seal(size: 84, color: Brand.danger, icon: Icons.favorite_border_rounded),
              const SizedBox(height: 16),
              const Text('หัวใจหมดแล้ว', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Brand.danger)),
              const SizedBox(height: 6),
              Text('หัวใจดวงถัดไปมาใน ${next?.inMinutes ?? 0} นาที', style: const TextStyle(fontSize: 17, color: Brand.muted)),
              const SizedBox(height: 24),
              Pressable(
                key: const Key('hearts-review'),
                color: Brand.ink,
                shade: Brand.ink,
                height: 54,
                onTap: () => context.go('/lesson/review'),
                semanticLabel: 'ทบทวนเพื่อรับหัวใจคืน',
                child: const Text('ทบทวนเพื่อรับหัวใจคืน', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
              const SizedBox(height: 12),
              Pressable(
                key: const Key('hearts-refill'),
                color: Colors.white,
                shade: app.coins >= kHeartRefillCost ? Brand.ink : Brand.line,
                borderWidth: 1.2,
                height: 54,
                onTap: app.coins >= kHeartRefillCost ? () => app.refillHearts() : null,
                semanticLabel: 'เติมหัวใจ $kHeartRefillCost กล้วย',
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const BananaIcon(size: 20),
                  const SizedBox(width: 6),
                  Text('เติมหัวใจ · $kHeartRefillCost กล้วย (มี ${app.coins})',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: app.coins >= kHeartRefillCost ? Brand.ink : Brand.disabledText)),
                ]),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: () => context.go('/home'), child: const Text('กลับหน้าหลัก')),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 16, 4),
        child: Row(
          children: [
            IconButton(icon: const Icon(Icons.close_rounded, size: 28), tooltip: 'ออกจากบทเรียน', onPressed: () => context.go('/home')),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text('${_at + 1} / ${_qs.length}',
                    style: const TextStyle(fontSize: 12, color: Brand.muted, fontFeatures: [FontFeature.tabularFigures()])),
                const SizedBox(height: 4),
                RuleBar(value: (_at + (_phase == _Phase.idle ? 0 : 1)) / _qs.length, height: 5),
              ]),
            ),
            const SizedBox(width: 12),
            Semantics(
              label: _practice ? 'บททบทวน ไม่เสียหัวใจ' : 'หัวใจเหลือ $_hearts',
              excludeSemantics: true,
              child: Row(children: [
                Icon(_practice ? Icons.all_inclusive_rounded : Icons.favorite_rounded, color: Brand.danger, size: 22),
                if (!_practice) ...[
                  const SizedBox(width: 3),
                  Text('$_hearts', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Brand.danger)),
                ],
              ]),
            ),
          ],
        ),
      );

  String _kindLabel(QKind k) => switch (k) {
        QKind.meaning => 'มาตรานี้ว่าอย่างไร',
        QKind.section => 'หลักนี้คือมาตราอะไร',
        QKind.blank => 'เติมคำให้ถูก',
        QKind.scramble => 'เรียงประโยค',
        QKind.match => 'จับคู่',
        QKind.order => 'เรียงลำดับ',
        QKind.recall => 'พิมพ์จากความจำ · AI ตรวจ',
      };

  List<Widget> _body() => switch (_q.kind) {
        QKind.meaning || QKind.section || QKind.blank => _choices(),
        QKind.scramble || QKind.order => _sequence(),
        QKind.match => _match(),
        QKind.recall => _recallBody(),
      };

  /// An answer tile: a ruled box; ink edge when chosen, green or red once checked.
  Widget _tile({Key? key, required String text, required bool selected, bool good = false, bool bad = false, bool dim = false, VoidCallback? onTap}) {
    final face = good ? Brand.greenSoft : bad ? Brand.dangerSoft : selected ? Brand.pearl : Colors.white;
    final edge = good ? Brand.green : bad ? Brand.danger : selected ? Brand.ink : Brand.line;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressable(
        key: key,
        color: face,
        shade: edge,
        borderWidth: selected || good || bad ? 1.8 : 1,
        onTap: onTap,
        semanticLabel: text,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text(arabic(text), style: TextStyle(fontSize: 17, color: dim ? Brand.muted : Brand.text, height: 1.4)),
        ),
      ),
    );
  }

  List<Widget> _choices() => [
        for (final (i, c) in _q.choices.indexed)
          _tile(
            key: Key('choice-$i'),
            text: c,
            selected: _picked == c,
            good: _phase != _Phase.idle && c == _q.answer,
            bad: _phase != _Phase.idle && c == _picked && c != _q.answer,
            onTap: _phase != _Phase.idle
                ? null
                : () {
                    _sfx.tap();
                    setState(() => _picked = c);
                  },
          ),
      ];

  List<Widget> _sequence() {
    final left = _q.parts.where((p) => !_seq.contains(p)).toList();
    return [
      Container(
        constraints: const BoxConstraints(minHeight: 120),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Brand.radiusSmall),
          border: Border.all(color: Brand.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, p) in _seq.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  onTap: _phase != _Phase.idle ? null : () => setState(() => _seq.removeAt(i)),
                  child: Text('${i + 1}. $p', style: const TextStyle(fontSize: 17, height: 1.35)),
                ),
              ),
            if (_seq.isEmpty) const Text('แตะข้อความด้านล่างตามลำดับ (แตะซ้ำเพื่อเอาออก)', style: TextStyle(color: Brand.muted)),
          ],
        ),
      ),
      const SizedBox(height: 14),
      for (final (i, p) in left.indexed)
        _tile(
          key: Key('part-$i'),
          text: p,
          selected: false,
          onTap: _phase != _Phase.idle
              ? null
              : () {
                  _sfx.tap();
                  setState(() => _seq.add(p));
                },
        ),
    ];
  }

  List<Widget> _match() {
    final pairOf = {for (final p in _q.pairs) p.a: p.b};
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Column(children: [
              for (final p in _q.pairs)
                _tile(
                  text: p.a,
                  selected: _selA == p.a,
                  good: _matched.contains(p.a),
                  dim: _matched.contains(p.a),
                  onTap: _matched.contains(p.a) || _phase != _Phase.idle
                      ? null
                      : () {
                          _sfx.tap();
                          setState(() => _selA = p.a);
                        },
                ),
            ]),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Column(children: [
              for (final b in _q.right)
                _tile(
                  text: b,
                  selected: false,
                  good: _matched.contains(b),
                  dim: _matched.contains(b),
                  onTap: _matched.contains(b) || _selA == null || _phase != _Phase.idle
                      ? null
                      : () {
                          if (pairOf[_selA] == b) {
                            _sfx.tap();
                            setState(() {
                              _matched.addAll([_selA!, b]);
                              _selA = null;
                            });
                            if (_matched.length == _q.pairs.length * 2) _score(_Phase.right);
                          } else {
                            _sfx.wrong();
                            _loseHeart();
                            setState(() {
                              _combo = 0;
                              _selA = null;
                            });
                            if (_hearts <= 0) _score(_Phase.wrong);
                          }
                        },
                ),
            ]),
          ),
        ],
      ),
    ];
  }

  List<Widget> _recallBody() => [
        TextField(
          key: const Key('recall-input'),
          controller: _recall,
          enabled: _phase == _Phase.idle && !_grading,
          minLines: 4,
          maxLines: 7,
          style: const TextStyle(fontSize: 18),
          decoration: const InputDecoration(hintText: 'พิมพ์หลักของมาตราตามที่จำได้'),
        ),
      ];

  Widget _checkBar() {
    if (_q.kind == QKind.match) return const SizedBox(height: 12);
    final ok = _canCheck;
    final label = _q.kind == QKind.recall ? (_grading ? 'AI กำลังตรวจ…' : 'ให้ AI ตรวจ') : 'ตรวจคำตอบ';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Brand.line))),
      child: Pressable(
        key: Key(_q.kind == QKind.recall ? 'recall-submit' : 'check'),
        color: ok ? Brand.ink : Brand.disabled,
        shade: ok ? Brand.ink : Brand.disabled,
        height: 54,
        onTap: ok ? _check : null,
        semanticLabel: label,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (_q.kind == QKind.recall) ...[
            _grading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                : Icon(Icons.auto_awesome_rounded, color: ok ? Colors.white : Brand.disabledText),
            const SizedBox(width: 8),
          ],
          Text(label, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: ok ? Colors.white : Brand.disabledText)),
        ]),
      ),
    );
  }

  Widget _feedback() {
    final (stamp, note, fg) = switch (_phase) {
      _Phase.right => ('ถูกต้อง', _combo > 1 ? 'ตอบถูกติดกัน $_combo ข้อ' : '', Brand.green),
      _Phase.close => ('เกือบถูก', 'โค้ชจะเอากลับมาให้ทบทวน', Brand.brass),
      _ => ('ยังไม่ถูก', '', Brand.danger),
    };
    final card = _q.card;
    final sec = _q.secs.isNotEmpty ? _q.secs.first : null;
    final terms = _q.kind == QKind.blank && card != null ? kCardNotes[card.k]?.terms ?? const <TermNote>[] : const <TermNote>[];
    return Container(
      key: const Key('feedback'),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.66),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: fg, width: 2))),
      child: SingleChildScrollView(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            Stamp(stamp, color: fg, fontSize: 20),
            const SizedBox(width: 14),
            Flexible(child: Text(note, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: fg))),
          ]),
          const SizedBox(height: 8),
          if (_grade != null) ...[
            const SizedBox(height: 6),
            _badge(_grade!.source, '${_grade!.ms} ms'),
            if (_grade!.why.isNotEmpty) Text(arabic(_grade!.why), style: const TextStyle(fontSize: 15, color: Brand.text, height: 1.45)),
          ],
          if (_phase != _Phase.right && _q.answer != null && _q.kind != QKind.match) ...[
            const SizedBox(height: 4),
            Text('คำตอบ: ${arabic(_q.answer!)}', style: const TextStyle(fontSize: 15, color: Brand.text)),
          ],
          if (_phase != _Phase.right && _q.isSequence) ...[
            const SizedBox(height: 4),
            Text('ลำดับที่ถูก: ${_q.answerSeq.join(' → ')}', style: const TextStyle(fontSize: 15, color: Brand.text)),
          ],
          if (terms.isNotEmpty) ...[
            const SizedBox(height: 10),
            TermNotes(terms: terms, answer: _q.answer),
          ] else if (_q.trap != null && _q.trap!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('จุดหลอก: ${_q.trap}', style: const TextStyle(fontSize: 14, color: Brand.muted)),
          ],
          if (sec != null)
            TextButton.icon(
              key: const Key('read-statute'),
              onPressed: () => showStatuteSheet(context, sec, card: card),
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text('ตัวบท + AI อธิบาย'),
            ),
          const SizedBox(height: 4),
          Pressable(
            key: const Key('next'),
            color: Brand.ink,
            shade: Brand.ink,
            height: 54,
            onTap: _next,
            semanticLabel: 'ดำเนินการต่อ',
            child: const Text('ดำเนินการต่อ', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ],
        ),
      ),
    );
  }

  Widget _result() {
    final clear = _over == 'clear';
    final secs = _clock.elapsed.inSeconds;
    final answered = _at + 1;
    final accuracy = answered == 0 ? 0 : (_correct * 100 / answered).round();
    final s = _summary;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    LawlingMonkey(outfit: context.read<AppProvider>().outfit, size: 96),
                    const Spacer(),
                    Stamp(clear ? 'ผ่าน' : 'ไม่ผ่าน', color: clear ? Brand.danger : Brand.muted, fontSize: 26, turn: -0.08),
                  ]),
                  const SizedBox(height: 16),
                  const SectionLabel('ผลการทำบทเรียน'),
                  const SizedBox(height: 2),
                  Text(clear ? 'จบบทเรียนแล้ว!' : 'หัวใจหมด',
                      key: const Key('result-title'),
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: clear ? Brand.ink : Brand.danger)),
                  const SizedBox(height: 8),
                  const Divider(color: Brand.ink, thickness: 1.2),
                  if (clear) ...[
                    LedgerRow('คะแนนที่ได้', '+$_gained XP'),
                    LedgerRow('ความแม่นยำ', '$accuracy%'),
                    LedgerRow('เวลา', '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')} นาที'),
                    if (s != null) LedgerRow('กล้วยที่ได้', '+${s.coinsEarned} กล้วย', valueColor: Brand.brass),
                    if (s != null && s.heartBack) const LedgerRow('หัวใจ', 'ได้คืน 1 ดวง', valueColor: Brand.danger),
                    if (s != null && s.streakUp) LedgerRow('สตรีค', '${s.streak} วันติดต่อกัน'),
                    if (s != null && s.goalReached) LedgerRow('เป้าหมายวันนี้', 'ถึงแล้ว (${s.xpToday}/${s.dailyGoal} XP)', valueColor: Brand.green),
                    if (_bestCombo >= 3) LedgerRow('ตอบถูกติดกันสูงสุด', '$_bestCombo ข้อ'),
                    if (s?.rankUp != null) ...[
                      const SizedBox(height: 10),
                      Row(children: [
                        const Seal(size: 30),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('เลื่อนระดับเป็น${s!.rankUp!.name}',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Brand.brass)),
                        ),
                      ]),
                    ],
                  ] else
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('XP บทนี้ไม่นับ แต่โค้ชจำจุดที่พลาดไว้ให้ทบทวนแล้ว ทบทวนเพื่อรับหัวใจคืนได้',
                          style: TextStyle(fontSize: 17, color: Brand.muted, height: 1.45)),
                    ),
                  const Divider(),
                  const SizedBox(height: 16),
                  Pressable(
                    key: const Key('result-home'),
                    color: Brand.ink,
                    shade: Brand.ink,
                    height: 54,
                    onTap: () => context.go('/home'),
                    semanticLabel: 'ดำเนินการต่อ',
                    child: const Text('ดำเนินการต่อ', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _badge(AiSource s, String extra) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: Brand.pearl, borderRadius: BorderRadius.circular(4), border: Border.all(color: Brand.line)),
        child: Text('${s.label} · $extra', style: const TextStyle(fontSize: 12, color: Brand.muted)),
      ),
    );

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../game/paragraphs.dart';
import '../models/content.dart';
import '../providers/app_provider.dart';
import '../widgets/pressable.dart';

/// Section flashcards: the section number on the front, the statute on the back.
/// Swipe between cards, tap to flip; "จำได้ / ยังไม่ได้" feeds the coach.
class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  final _pages = PageController(viewportFraction: 0.88);
  final _flipped = <int>{};
  int _at = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final pack = app.pack;
    if (pack == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    // Cards in course order; each knows its chapter.
    final items = <(LawCard, Unit)>[];
    final seen = <String>{};
    for (final u in pack.units) {
      for (final c in u.cards) {
        if (seen.add(c.k)) items.add((c, u));
      }
    }
    void go(int i) => _pages.animateToPage(i.clamp(0, items.length - 1), duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    void mark(bool knew) {
      app.recordFlashcard(items[_at].$1.k, knew);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        duration: const Duration(milliseconds: 1200),
        content: Text(knew ? 'เยี่ยม โค้ชจะเว้นระยะการทวนมาตรานี้ให้นานขึ้น' : 'โค้ชจะเอามาตรานี้กลับมาให้ทวนเร็ว ๆ นี้'),
      ));
      if (_at < items.length - 1) go(_at + 1);
    }

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('การ์ดมาตรา')),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const SectionLabel('จำได้แล้ว'),
                const Spacer(),
                Text('${app.knownCount} / ${items.length} มาตรา',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Brand.ink, fontFeatures: [FontFeature.tabularFigures()])),
              ]),
              const SizedBox(height: 6),
              RuleBar(value: items.isEmpty ? 0 : app.knownCount / items.length),
              const SizedBox(height: 8),
              Row(children: [
                Text('ใบที่ ${_at + 1} / ${items.length}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.ink, fontFeatures: [FontFeature.tabularFigures()])),
                const Spacer(),
                const Text('แตะการ์ดเพื่อพลิก · ปัดเพื่อเปลี่ยน', style: TextStyle(fontSize: 13, color: Brand.muted)),
              ]),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: items.length,
              onPageChanged: (i) => setState(() => _at = i),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                child: _Card(
                  key: ValueKey(items[i].$1.k),
                  known: app.knows(items[i].$1.k),
                  card: items[i].$1,
                  unit: items[i].$2,
                  law: pack.law,
                  flipped: _flipped.contains(i),
                  onFlip: () => setState(() => _flipped.contains(i) ? _flipped.remove(i) : _flipped.add(i)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Row(children: [
              Expanded(
                child: Pressable(
                  key: const Key('flash-again'),
                  color: Colors.white,
                  shade: Brand.ink,
                  borderWidth: 1.2,
                  height: 50,
                  onTap: () => mark(false),
                  semanticLabel: 'ยังจำไม่ได้',
                  child: const Text('ยังจำไม่ได้', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Pressable(
                  key: const Key('flash-knew'),
                  color: Brand.ink,
                  shade: Brand.ink,
                  height: 50,
                  onTap: () => mark(true),
                  semanticLabel: 'จำได้แล้ว',
                  child: const Text('จำได้แล้ว', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final LawCard card;
  final Unit unit;
  final String law;
  final bool flipped;
  final bool known;
  final VoidCallback onFlip;
  const _Card({super.key, required this.card, required this.unit, required this.law, required this.flipped, required this.known, required this.onFlip});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: flipped ? 'ตัวบทมาตรา ${card.k} แตะเพื่อพลิกกลับ' : 'มาตรา ${card.k} แตะเพื่อดูตัวบท',
      child: GestureDetector(
        onTap: onFlip,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: flipped ? pi : 0),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeInOutCubic,
          builder: (_, a, _) {
            final back = a > pi / 2;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(a),
              child: back
                  ? Transform(alignment: Alignment.center, transform: Matrix4.identity()..rotateY(pi), child: _back(context))
                  : _front(),
            );
          },
        ),
      ),
    );
  }

  BoxDecoration get _paper => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Brand.radius),
        border: Border.all(color: Brand.line),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4))],
      );

  Widget _front() => Container(
        decoration: _paper,
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          SectionLabel(unit.title),
          if (known)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.check_rounded, size: 16, color: Brand.green),
                SizedBox(width: 4),
                Text('จำได้แล้ว', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Brand.green)),
              ]),
            ),
          const Spacer(),
          const Seal(size: 64),
          const SizedBox(height: 16),
          const Text('ป.พ.พ.', style: TextStyle(fontSize: 20, color: Brand.muted)),
          Text('มาตรา ${card.k}', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: Brand.ink)),
          const Spacer(),
          const Text('มาตรานี้ว่าไว้ว่าอย่างไร? แตะเพื่อดูตัวบท', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Brand.brass)),
        ]),
      );

  Widget _back(BuildContext context) {
    final app = context.read<AppProvider>();
    return Container(
      decoration: _paper,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: FutureBuilder(
        future: app.statutes.get(law, card.k),
        builder: (_, snap) {
          final st = snap.data;
          final text = st != null ? arabic(layoutStatute(card.k, st.text)) : card.core.replaceAll(' · ', '\n');
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionLabel('ป.พ.พ. มาตรา ${card.k}'),
            const SizedBox(height: 10),
            Expanded(
              child: SingleChildScrollView(
                child: Text(text, style: const TextStyle(fontSize: 18, height: 1.6, color: Brand.text)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              st != null ? 'ตัวบทจาก${st.source}' : (snap.connectionState == ConnectionState.waiting ? 'กำลังเปิดตัวบท…' : 'หลักของมาตรา (เปิดตัวบทไม่ได้ตอนนี้)'),
              style: const TextStyle(fontSize: 12, color: Brand.muted),
            ),
          ]);
        },
      ),
    );
  }
}

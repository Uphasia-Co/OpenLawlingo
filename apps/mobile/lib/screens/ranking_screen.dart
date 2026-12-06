import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../game/mechanics.dart';
import '../providers/app_provider.dart';
import '../services/progress_store.dart';
import '../widgets/monkey.dart';

/// อันดับ: every player by total XP (each with their ลอว์ลิง in its outfit),
/// then the law-career ladder showing where you stand.
class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  late Future<List<LeaderRow>?> _rows;

  @override
  void initState() {
    super.initState();
    _rows = context.read<AppProvider>().leaderboard();
  }

  Future<void> _refresh() async {
    final f = context.read<AppProvider>().leaderboard();
    setState(() => _rows = f);
    await f;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('อันดับ')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: FutureBuilder<List<LeaderRow>?>(
                  future: _rows,
                  builder: (context, snap) {
                    final rows = snap.data;
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        const SectionLabel('อันดับคะแนนรวม'),
                        const Spacer(),
                        if (rows != null) Text('${rows.length} คน', style: const TextStyle(fontSize: 13, color: Brand.muted)),
                      ]),
                      const SizedBox(height: 8),
                      if (snap.connectionState == ConnectionState.waiting)
                        const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
                      else if (app.isGuest)
                        _Empty(
                          title: 'สมัครสมาชิกเพื่อขึ้นอันดับ',
                          body: 'โหมดทดลองเก็บคะแนนไว้ในเครื่องนี้เท่านั้น สมัครแล้ว XP ของคุณจะขึ้นกระดานนี้',
                          action: ('สมัครสมาชิก', () => context.go('/auth?tab=register')),
                        )
                      else if (rows == null)
                        const _Empty(title: 'เปิดอันดับไม่ได้ตอนนี้', body: 'ตรวจการเชื่อมต่อแล้วดึงลงเพื่อลองใหม่')
                      else if (rows.isEmpty)
                        const _Empty(title: 'ยังไม่มีใครบนกระดาน', body: 'ทำบทเรียนแรกแล้วชวนเพื่อนในเซกเดียวกันมาแข่งท่องมาตรา')
                      else
                        for (var i = 0; i < rows.length; i++) ...[
                          if (i > 0 && rows[i].pos > rows[i - 1].pos + 1)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 2),
                              child: Center(child: Text('⋮', style: TextStyle(color: Brand.muted))),
                            ),
                          _Row(row: rows[i]),
                        ],
                    ]);
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            _Ladder(xp: app.xp),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final LeaderRow row;
  const _Row({required this.row});

  @override
  Widget build(BuildContext context) {
    final rank = rankForXp(row.xp);
    final top = row.pos <= 3;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
      decoration: BoxDecoration(
        color: row.me ? Brand.pearl : Colors.white,
        borderRadius: BorderRadius.circular(Brand.radiusSmall),
        border: Border.all(color: row.me ? Brand.ink : Colors.transparent, width: 1.4),
      ),
      child: Row(children: [
        SizedBox(
          width: 30,
          child: Text('${row.pos}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: top ? 20 : 16, fontWeight: FontWeight.w700, color: top ? Brand.brass : Brand.muted)),
        ),
        LawlingMonkey(outfit: row.outfit, size: 44),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(row.me ? '${row.name} (คุณ)' : row.name,
                style: TextStyle(fontSize: 16, fontWeight: row.me ? FontWeight.w700 : FontWeight.w600, color: Brand.ink)),
            Text(rank.name, style: const TextStyle(fontSize: 12, color: Brand.muted)),
          ]),
        ),
        Text('${row.xp} XP',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Brand.ink, fontFeatures: [FontFeature.tabularFigures()])),
      ]),
    );
  }
}

class _Empty extends StatelessWidget {
  final String title, body;
  final (String, VoidCallback)? action;
  const _Empty({required this.title, required this.body, this.action});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(children: [
          const LawlingMonkey(size: 88),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink)),
          const SizedBox(height: 4),
          Text(body, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: Brand.muted, height: 1.45)),
          if (action != null) ...[
            const SizedBox(height: 10),
            FilledButton(onPressed: action!.$2, child: Text(action!.$1)),
          ],
        ]),
      );
}

/// The law-career ranks, lowest at the bottom, with the player's place marked.
class _Ladder extends StatelessWidget {
  final int xp;
  const _Ladder({required this.xp});

  @override
  Widget build(BuildContext context) {
    final mine = rankForXp(xp);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const SectionLabel('บันไดระดับ'),
            const Spacer(),
            Text('คุณ $xp XP', style: const TextStyle(fontSize: 13, color: Brand.muted)),
          ]),
          const SizedBox(height: 6),
          for (final r in kRanks.reversed) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(children: [
                Icon(
                  r.name == mine.name ? Icons.play_arrow_rounded : (xp >= r.minXp ? Icons.check_rounded : Icons.lock_outline_rounded),
                  size: 18,
                  color: r.name == mine.name ? Brand.ink : (xp >= r.minXp ? Brand.green : Brand.disabledText),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(r.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: r.name == mine.name ? FontWeight.w700 : FontWeight.w500,
                        color: xp >= r.minXp ? Brand.ink : Brand.muted,
                      )),
                ),
                Text('${r.minXp} XP', style: const TextStyle(fontSize: 13, color: Brand.muted, fontFeatures: [FontFeature.tabularFigures()])),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}

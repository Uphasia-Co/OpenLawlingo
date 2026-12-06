import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../game/mechanics.dart';
import '../models/content.dart';
import '../providers/app_provider.dart';
import '../services/ai/gemma_service.dart';
import '../services/coach.dart';
import '../widgets/pressable.dart';
import '../widgets/monkey.dart';
import '../widgets/wardrobe.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final pack = app.pack;
    if (pack == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final queue = app.reviewQueue;
    final pos = app.pathPosition;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              streak: app.streak,
              coins: app.coins,
              hearts: app.hearts,
              onShop: () => showShop(context),
              onSettings: () => context.go('/settings'),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                children: [
                  // Ton, 29 Nov: one box on top: ลอว์ลิง, rank and XP, then what to do next.
                  _ContinueCard(
                    pack: pack,
                    unit: pos.unit,
                    node: pos.node,
                    outfit: app.outfit,
                    rank: app.rank,
                    rankProgress: app.rankProgressValue,
                    xp: app.xp,
                  ),
                  const SizedBox(height: 12),
                  _Overview(
                    pack: pack,
                    stateOf: (u, n) => u < pos.unit || (u == pos.unit && n < pos.node)
                        ? _NodeState.done
                        : (u == pos.unit && n == pos.node ? _NodeState.current : _NodeState.locked),
                  ),
                  const SizedBox(height: 12),
                  _FlashcardsEntry(count: pack.allCards.length, known: app.knownCount),
                  const SizedBox(height: 12),
                  _CoachCard(
                    headline: Coach.headline(queue, pack),
                    count: queue.length,
                    gemma: app.gemma.state,
                    onReview: queue.isEmpty ? null : () => context.go('/lesson/review'),
                  ),
                  const SizedBox(height: 12),
                  _GoalCard(xpToday: app.xpToday, goal: app.dailyGoal),
                  const SizedBox(height: 12),
                  _QuestsCard(quests: app.quests, onClaim: (id) => app.claimQuest(id)),
                  const SizedBox(height: 12),
                  Text(
                    'เนื้อหา: law.uphasia.com · เวอร์ชัน ${pack.version} (${switch (pack.source) {
                      'live' => 'อัปเดตสด',
                      'cache' => 'แคชในเครื่อง',
                      _ => 'ชุดที่ติดมากับแอป',
                    }})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: Brand.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Coins, hearts and streak freezes: refill hearts or buy a freeze.
Future<void> showShop(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Consumer<AppProvider>(
      builder: (ctx, app, _) {
        final next = app.nextHeartIn;
        Future<void> buy(Future<bool> Function() f, String okText) async {
          final ok = await f();
          if (!ctx.mounted) return;
          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(ok ? okText : 'กล้วยไม่พอ หรือมีครบแล้ว')));
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const Text('ร้านค้า', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Brand.ink)),
                const Spacer(),
                const BananaIcon(size: 22),
                const SizedBox(width: 4),
                Text('${app.coins} กล้วย', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              Text(
                app.hearts >= kMaxHearts
                    ? 'หัวใจเต็ม $kMaxHearts ดวง'
                    : 'หัวใจ ${app.hearts}/$kMaxHearts · ดวงถัดไปใน ${next?.inMinutes ?? 0} นาที · หรือเล่นบททบทวนเพื่อรับคืน',
                style: const TextStyle(color: Brand.muted),
              ),
              const SizedBox(height: 8),
              const Divider(),
              _ShopItem(
                icon: Icons.favorite_border_rounded,
                iconColor: Brand.danger,
                title: 'เติมหัวใจให้เต็ม',
                price: kHeartRefillCost,
                enabled: app.hearts < kMaxHearts && app.coins >= kHeartRefillCost,
                onBuy: () => buy(app.refillHearts, 'เติมหัวใจเต็มแล้ว'),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  LawlingMonkey(outfit: app.outfit, size: 40),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('ชุดของลอว์ลิง', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Brand.ink)),
                  ),
                  TextButton(
                    key: const Key('shop-wardrobe'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      showWardrobe(context);
                    },
                    child: const Text('เปิดตู้เสื้อผ้า'),
                  ),
                ]),
              ),
              const Divider(),
              _ShopItem(
                icon: Icons.event_available_outlined,
                iconColor: Brand.ink,
                title: 'บัตรพักสตรีค (มี ${app.streakFreezes}/$kMaxStreakFreezes)',
                price: kStreakFreezeCost,
                enabled: app.streakFreezes < kMaxStreakFreezes && app.coins >= kStreakFreezeCost,
                onBuy: () => buy(app.buyStreakFreeze, 'ได้บัตรพักสตรีคแล้ว ขาดได้ 1 วันโดยสตรีคไม่หาย'),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _ShopItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final int price;
  final bool enabled;
  final VoidCallback onBuy;
  const _ShopItem({required this.icon, required this.iconColor, required this.title, required this.price, required this.enabled, required this.onBuy});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(icon, color: iconColor, size: 28),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Brand.ink))),
        Pressable(
          color: enabled ? Brand.ink : Brand.disabled,
          shade: enabled ? Brand.ink : Brand.disabled,
          width: 96,
          height: 42,
          onTap: enabled ? onBuy : null,
          semanticLabel: 'ซื้อ $title ราคา $price กล้วย',
          child: Text('$price กล้วย',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: enabled ? Colors.white : Brand.disabledText)),
        ),
      ]),
    );
  }
}

class _TopBar extends StatelessWidget {
  final int streak, coins, hearts;
  final VoidCallback onShop, onSettings;
  const _TopBar({required this.streak, required this.coins, required this.hearts, required this.onShop, required this.onSettings});

  @override
  Widget build(BuildContext context) {
    Widget stat(Widget icon, String value, String label) => Semantics(
          label: label,
          excludeSemantics: true,
          child: Row(children: [
            icon,
            const SizedBox(width: 3),
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Brand.ink)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Brand.line))),
      child: Row(
        children: [
          const Seal(size: 34),
          const SizedBox(width: 10),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('ลอว์ลิง', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Brand.ink, height: 1.1)),
            Text('ท่องมาตรา ป.พ.พ.', style: TextStyle(fontSize: 12, color: Brand.muted, height: 1.2)),
          ]),
          const Spacer(),
          stat(Icon(Icons.event_available_outlined, size: 20, color: streak > 0 ? Brand.brass : Brand.disabledText), '$streak', 'สตรีค $streak วัน'),
          const SizedBox(width: 6),
          InkWell(
            key: const Key('home-shop'),
            borderRadius: BorderRadius.circular(6),
            onTap: onShop,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Row(children: [
                stat(const BananaIcon(size: 20), '$coins', '$coins กล้วย เปิดร้านค้า'),
                const SizedBox(width: 10),
                stat(const Icon(Icons.favorite_rounded, size: 20, color: Brand.danger), '$hearts', 'หัวใจ $hearts ดวง'),
              ]),
            ),
          ),
          IconButton(
            key: const Key('home-settings'),
            tooltip: 'บัญชีและตั้งค่า',
            icon: const Icon(Icons.account_circle_outlined, color: Brand.ink),
            onPressed: onSettings,
          ),
        ],
      ),
    );
  }
}

/// A plain ruled card with a brass heading, like a section of a form.
class _Panel extends StatelessWidget {
  final String label;
  final Widget? trailing;
  final List<Widget> children;
  const _Panel({required this.label, this.trailing, required this.children});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [SectionLabel(label), const Spacer(), ?trailing]),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        ),
      );
}

class _GoalCard extends StatelessWidget {
  final int xpToday, goal;
  const _GoalCard({required this.xpToday, required this.goal});

  @override
  Widget build(BuildContext context) {
    final done = xpToday >= goal;
    return _Panel(
      label: 'เป้าหมายวันนี้',
      trailing: Text('$xpToday / $goal XP',
          style: const TextStyle(fontSize: 15, color: Brand.ink, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
      children: [
        RuleBar(value: xpToday / goal),
        if (done) ...[
          const SizedBox(height: 8),
          const Row(children: [
            Icon(Icons.check_rounded, size: 18, color: Brand.green),
            SizedBox(width: 4),
            Text('ถึงเป้าหมายวันนี้แล้ว', style: TextStyle(fontSize: 15, color: Brand.green, fontWeight: FontWeight.w700)),
          ]),
        ],
      ],
    );
  }
}

class _QuestsCard extends StatelessWidget {
  final List<DailyQuest> quests;
  final void Function(String id) onClaim;
  const _QuestsCard({required this.quests, required this.onClaim});

  @override
  Widget build(BuildContext context) {
    return _Panel(
      label: 'ภารกิจประจำวัน',
      children: [
        for (final (i, q) in quests.indexed) ...[
          if (i > 0) const Divider(height: 14),
          Row(children: [
            SizedBox(
              width: 22,
              child: Text('${i + 1}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Brand.brass)),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(q.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Brand.text)),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(child: RuleBar(value: q.progress, height: 4)),
                  const SizedBox(width: 8),
                  Text('${q.current}/${q.target}', style: const TextStyle(fontSize: 13, color: Brand.muted)),
                ]),
              ]),
            ),
            const SizedBox(width: 12),
            if (q.claimed)
              const Row(children: [
                Icon(Icons.check_rounded, color: Brand.green, size: 18, semanticLabel: 'รับรางวัลแล้ว'),
                Text('รับแล้ว', style: TextStyle(fontSize: 14, color: Brand.green, fontWeight: FontWeight.w700)),
              ])
            else
              Pressable(
                key: Key('quest-${q.id}'),
                color: q.claimable ? Brand.ink : Colors.white,
                shade: q.claimable ? Brand.ink : Brand.line,
                width: 78,
                height: 34,
                onTap: q.claimable ? () => onClaim(q.id) : null,
                semanticLabel: 'รับ ${q.reward} กล้วย',
                child: Text('+${q.reward} กล้วย',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: q.claimable ? Colors.white : Brand.muted)),
              ),
          ]),
        ],
      ],
    );
  }
}

class _CoachCard extends StatelessWidget {
  final String headline;
  final int count;
  final GemmaState gemma;
  final VoidCallback? onReview;
  const _CoachCard({required this.headline, required this.count, required this.gemma, this.onReview});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (gemma) {
      GemmaState.ready => ('Gemma พร้อมบนเครื่อง · ออฟไลน์ได้', Brand.green),
      GemmaState.loading => ('กำลังโหลด Gemma บนเครื่อง…', Brand.brass),
      GemmaState.failed => ('Gemma โหลดไม่ได้ · ใช้ Claude แทน', Brand.danger),
      GemmaState.off => ('รุ่นนี้ไม่มี AI บนเครื่อง · ใช้ Claude/กฎ', Brand.muted),
    };
    return _Panel(
      label: 'โค้ช AI',
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.memory_rounded, size: 14, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: color)),
      ]),
      children: [
        Text(headline, style: const TextStyle(fontSize: 18, color: Brand.ink, height: 1.4)),
        if (onReview != null) ...[
          const SizedBox(height: 12),
          Pressable(
            key: const Key('home-review'),
            color: Brand.ink,
            shade: Brand.ink,
            height: 48,
            onTap: onReview,
            semanticLabel: 'ทบทวน $count มาตรา ได้หัวใจคืน',
            child: Text('ทบทวน $count มาตรา · ได้หัวใจคืน',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ],
      ],
    );
  }
}

/// Way in to the flashcards: section number on the front, statute on the back.
class _FlashcardsEntry extends StatelessWidget {
  final int count, known;
  const _FlashcardsEntry({required this.count, required this.known});

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          key: const Key('home-cards'),
          borderRadius: BorderRadius.circular(Brand.radius),
          onTap: () => context.go('/cards'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(children: [
              const Icon(Icons.style_rounded, color: Brand.brass, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Expanded(child: Text('การ์ดมาตรา', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink))),
                    Text('จำได้แล้ว $known / $count',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Brand.ink, fontFeatures: [FontFeature.tabularFigures()])),
                  ]),
                  const SizedBox(height: 6),
                  RuleBar(value: count == 0 ? 0 : known / count, height: 5),
                  const SizedBox(height: 4),
                  const Text('ด้านหน้าเลขมาตรา ด้านหลังตัวบท', style: TextStyle(fontSize: 13, color: Brand.muted)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: Brand.muted),
            ]),
          ),
        ),
      );
}

enum _NodeState { done, current, locked }

String _nodeName(Unit unit, int node) =>
    node == kNodesPerUnit - 1 ? 'ทบทวนบท ${unit.title}' : 'บทเรียน ${node + 1} · ${unit.title}';

String _nodeLabel(Unit unit, int node, _NodeState state) =>
    '${_nodeName(unit, node)}${state == _NodeState.done ? ' · ผ่านแล้ว' : state == _NodeState.locked ? ' · ล็อกอยู่' : ' · เริ่ม'}';

void _openNode(BuildContext context, Unit unit, int node, _NodeState state) {
  if (state == _NodeState.locked) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ผ่านบทเรียนก่อนหน้าก่อน แล้วจะปลดล็อก')));
    return;
  }
  context.go('/lesson/${unit.id}?node=$node');
}

/// The one thing to do next, at the top of home.
class _ContinueCard extends StatelessWidget {
  final ContentPack pack;
  final int unit, node;
  final String outfit;
  final Rank rank;
  final double rankProgress;
  final int xp;
  const _ContinueCard({
    required this.pack,
    required this.unit,
    required this.node,
    required this.outfit,
    required this.rank,
    required this.rankProgress,
    required this.xp,
  });

  @override
  Widget build(BuildContext context) {
    final finished = unit >= pack.units.length;
    final u = finished ? null : pack.units[unit];
    final review = node == kNodesPerUnit - 1;
    final next = rank.nextXp;
    final nextRank = next == null ? null : rankForXp(next);
    return Card(
      color: Brand.pearl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            // ลอว์ลิง in today's outfit; tap to open the wardrobe.
            Semantics(
              button: true,
              label: 'แต่งตัวให้ลอว์ลิง',
              child: InkWell(
                key: const Key('home-monkey'),
                borderRadius: BorderRadius.circular(Brand.radius),
                onTap: () => showWardrobe(context),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  LawlingMonkey(outfit: outfit, size: 84),
                  const Text('แต่งตัว', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Brand.brass)),
                ]),
              ),
            ),
            const SizedBox(width: 12),
            // Rank and XP, with the way to the next rank.
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionLabel('ระดับ'),
                Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  Flexible(child: Text(rank.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Brand.ink))),
                  const SizedBox(width: 8),
                  Text('$xp XP',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Brand.brass, fontFeatures: [FontFeature.tabularFigures()])),
                ]),
                const SizedBox(height: 6),
                RuleBar(value: rankProgress, height: 5),
                const SizedBox(height: 4),
                Text(nextRank == null ? 'ระดับสูงสุดแล้ว' : 'อีก ${next! - xp} XP เป็น${nextRank.name}',
                    style: const TextStyle(fontSize: 13, color: Brand.muted)),
              ]),
            ),
          ]),
          const Divider(height: 24),
          SectionLabel(finished ? 'ผ่านครบทุกบทแล้ว' : 'เรียนต่อ'),
          const SizedBox(height: 2),
          if (u == null)
            const Text('ทบทวนกับโค้ชเพื่อรักษาความจำ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Brand.ink))
          else ...[
            Text('บทที่ ${unit + 1} · ${review ? 'ทบทวนท้ายบท' : 'บทเรียนที่ ${node + 1}'}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Brand.ink)),
            Text(u.title, style: const TextStyle(fontSize: 15, color: Brand.muted, height: 1.4)),
          ],
          if (u != null) ...[
            const SizedBox(height: 12),
            Pressable(
              key: const Key('home-continue'),
              color: Brand.ink,
              shade: Brand.ink,
              height: 50,
              onTap: () => _openNode(context, u, node, _NodeState.current),
              semanticLabel: _nodeLabel(u, node, _NodeState.current),
              child: Text(review ? 'ทบทวนท้ายบท' : 'เริ่มบทเรียน',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Every chapter on one screen: a row per chapter, a cell per lesson.
class _Overview extends StatelessWidget {
  final ContentPack pack;
  final _NodeState Function(int unit, int node) stateOf;
  const _Overview({required this.pack, required this.stateOf});

  @override
  Widget build(BuildContext context) {
    final total = pack.units.length * kNodesPerUnit;
    var done = 0;
    for (var u = 0; u < pack.units.length; u++) {
      for (var n = 0; n < kNodesPerUnit; n++) {
        if (stateOf(u, n) == _NodeState.done) done++;
      }
    }
    const cellW = 44.0;
    Widget head(String t) => SizedBox(
        width: cellW, child: Text(t, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Brand.muted, height: 1.2)));
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const SectionLabel('ภาพรวมบทเรียน'),
            const Spacer(),
            Text('$done / $total ผ่านแล้ว',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Brand.ink, fontFeatures: [FontFeature.tabularFigures()])),
          ]),
          const SizedBox(height: 8),
          RuleBar(value: total == 0 ? 0 : done / total),
          const SizedBox(height: 6),
          Text('${pack.allCards.length} มาตรา · ${pack.units.length} บท · ชุดฝึก ${pack.set}',
              style: const TextStyle(fontSize: 12, color: Brand.muted)),
          const SizedBox(height: 8),
          Row(children: [const Expanded(child: SizedBox()), head('บทเรียน 1'), head('บทเรียน 2'), head('ทบทวน')]),
          for (var u = 0; u < pack.units.length; u++) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                SizedBox(
                  width: 24,
                  child: Text('${u + 1}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.brass)),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // Full text, wrapped: never cut with "…" (Ton, 29 Nov).
                    Text(_topic(pack.units[u].title),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.ink, height: 1.35)),
                    Text(_meta(pack.units[u].title, pack.units[u].cards.length),
                        style: const TextStyle(fontSize: 12, color: Brand.muted, height: 1.3)),
                  ]),
                ),
                const SizedBox(width: 6),
                for (var n = 0; n < kNodesPerUnit; n++)
                  SizedBox(width: cellW, child: Center(child: _Cell(unit: pack.units[u], node: n, state: stateOf(u, n)))),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  /// "ควิซ 4 ก.ย. · สภาพบุคคลและผู้เยาว์": the topic in bold, the quiz date on the line below.
  static String _topic(String t) {
    final parts = t.split(' · ');
    return parts.length > 1 ? parts.sublist(1).join(' · ') : t;
  }

  static String _meta(String t, int count) {
    final parts = t.split(' · ');
    return parts.length > 1 ? '${parts.first} · $count มาตรา' : '$count มาตรา';
  }
}

class _Cell extends StatelessWidget {
  final Unit unit;
  final int node;
  final _NodeState state;
  const _Cell({required this.unit, required this.node, required this.state});

  @override
  Widget build(BuildContext context) {
    final (bg, border, icon, color) = switch (state) {
      _NodeState.done => (Brand.green, Brand.green, Icons.check_rounded, Colors.white),
      _NodeState.current => (Brand.ink, Brand.ink, Icons.play_arrow_rounded, Colors.white),
      _NodeState.locked => (Colors.white, Brand.line, Icons.lock_outline_rounded, Brand.disabledText),
    };
    return Semantics(
      button: true,
      label: _nodeLabel(unit, node, state),
      excludeSemantics: true,
      child: InkWell(
        key: Key('node-${unit.id}-$node'),
        borderRadius: BorderRadius.circular(Brand.radiusSmall),
        onTap: () => _openNode(context, unit, node, state),
        child: Container(
          width: 34,
          height: 30,
          decoration: BoxDecoration(color: bg, border: Border.all(color: border), borderRadius: BorderRadius.circular(Brand.radiusSmall)),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

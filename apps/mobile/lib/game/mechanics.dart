import 'dart:math';

import 'package:flutter/material.dart';

import '../core/brand.dart';

/// Game economy for Lawlingo: hearts that refill over time, coins, daily
/// quests and law-career ranks. Pure functions so they are unit tested.
/// (Rules merged from a parallel session's draft, restyled to Lawlingo.)
const int kMaxHearts = 5;
const Duration kHeartRegenInterval = Duration(minutes: 30);
const int kStarterCoins = 50;
const int kLessonClearCoins = 10;
const int kHeartRefillCost = 20;
const int kStreakFreezeCost = 30;
const int kMaxStreakFreezes = 2;

/// Hearts after regeneration: +1 every [kHeartRegenInterval] since
/// [lastHeartAt], up to [kMaxHearts]. Returns the new anchor time and how long
/// until the next heart (null when full).
({int hearts, DateTime? lastHeartAt, Duration? nextIn}) computeHearts({
  required int storedHearts,
  required DateTime? lastHeartAt,
  required DateTime now,
}) {
  final clamped = storedHearts.clamp(0, kMaxHearts);
  if (clamped >= kMaxHearts) return (hearts: kMaxHearts, lastHeartAt: null, nextIn: null);
  if (lastHeartAt == null || now.isBefore(lastHeartAt)) {
    return (hearts: clamped, lastHeartAt: now, nextIn: kHeartRegenInterval);
  }
  final gained = now.difference(lastHeartAt).inMinutes ~/ kHeartRegenInterval.inMinutes;
  final next = min(kMaxHearts, clamped + gained);
  if (next >= kMaxHearts) return (hearts: kMaxHearts, lastHeartAt: null, nextIn: null);
  final anchor = lastHeartAt.add(kHeartRegenInterval * gained);
  final rem = kHeartRegenInterval - now.difference(anchor);
  return (hearts: next, lastHeartAt: anchor, nextIn: rem.isNegative ? Duration.zero : rem);
}

class DailyQuest {
  final String id;
  final String title;
  final int target;
  final int current;
  final int reward; // coins
  final bool claimed;
  final IconData icon;
  final Color color;
  const DailyQuest({
    required this.id,
    required this.title,
    required this.target,
    required this.current,
    required this.reward,
    required this.claimed,
    required this.icon,
    required this.color,
  });

  double get progress => target <= 0 ? 1 : (current / target).clamp(0, 1).toDouble();
  bool get completed => current >= target;
  bool get claimable => completed && !claimed;
}

/// Today's three quests.
List<DailyQuest> buildDailyQuests({
  required int xpToday,
  required int lessonsToday,
  required int bestComboToday,
  required int recallsToday,
  required Set<String> claimed,
}) =>
    [
      DailyQuest(
        id: 'xp30',
        title: 'เก็บ 30 XP วันนี้',
        target: 30,
        current: min(xpToday, 30),
        reward: 15,
        claimed: claimed.contains('xp30'),
        icon: Icons.bolt_rounded,
        color: Brand.gold,
      ),
      DailyQuest(
        id: 'combo5',
        title: 'ตอบถูกติดกัน 5 ข้อ',
        target: 5,
        current: min(bestComboToday, 5),
        reward: 20,
        claimed: claimed.contains('combo5'),
        icon: Icons.local_fire_department_rounded,
        color: const Color(0xFFEA580C),
      ),
      DailyQuest(
        id: 'recall2',
        title: 'พิมพ์มาตราจากความจำ 2 ครั้ง',
        target: 2,
        current: min(recallsToday, 2),
        reward: 25,
        claimed: claimed.contains('recall2'),
        icon: Icons.edit_note_rounded,
        color: Brand.blue,
      ),
    ];

/// Law-career ranks earned by total XP.
class Rank {
  final String name;
  final int minXp;
  final int? nextXp;
  final Color color;
  const Rank(this.name, this.minXp, this.nextXp, this.color);
}

const List<Rank> kRanks = [
  Rank('ผู้ฝึกหัด', 0, 150, Color(0xFF8A97B3)),
  Rank('นักศึกษากฎหมาย', 150, 400, Color(0xFF2B59C3)),
  Rank('เนติบัณฑิต', 400, 800, Color(0xFF0E9F6E)),
  Rank('ทนายความ', 800, 1400, Color(0xFF7C3AED)),
  Rank('อัยการ', 1400, 2200, Color(0xFFDB2777)),
  Rank('ผู้พิพากษา', 2200, 3500, Color(0xFF1B3A8C)),
  Rank('ผู้พิพากษาศาลฎีกา', 3500, null, Color(0xFF9A6E00)),
];

Rank rankForXp(int xp) {
  var best = kRanks.first;
  for (final r in kRanks) {
    if (xp >= r.minXp) best = r;
  }
  return best;
}

double rankProgress(int xp) {
  final r = rankForXp(xp);
  if (r.nextXp == null) return 1;
  return ((xp - r.minXp) / (r.nextXp! - r.minXp)).clamp(0, 1).toDouble();
}

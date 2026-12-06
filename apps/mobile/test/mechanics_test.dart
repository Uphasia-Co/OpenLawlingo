import 'package:flutter_test/flutter_test.dart';
import 'package:open_lawlingo_mobile/game/mechanics.dart';
import 'package:open_lawlingo_mobile/services/progress_store.dart';

void main() {
  final t0 = DateTime(2026, 11, 29, 9, 0);

  group('hearts refill', () {
    test('full stays full', () {
      final h = computeHearts(storedHearts: 5, lastHeartAt: null, now: t0);
      expect(h.hearts, 5);
      expect(h.nextIn, isNull);
    });
    test('+1 heart every 30 minutes, anchored to the last refill', () {
      final h = computeHearts(storedHearts: 2, lastHeartAt: t0, now: t0.add(const Duration(minutes: 65)));
      expect(h.hearts, 4);
      expect(h.lastHeartAt, t0.add(const Duration(minutes: 60)));
      expect(h.nextIn, const Duration(minutes: 25));
    });
    test('never above the maximum', () {
      final h = computeHearts(storedHearts: 1, lastHeartAt: t0, now: t0.add(const Duration(hours: 10)));
      expect(h.hearts, kMaxHearts);
      expect(h.lastHeartAt, isNull);
    });
  });

  group('daily quests', () {
    test('progress, completion and claiming', () {
      final qs = buildDailyQuests(xpToday: 40, lessonsToday: 1, bestComboToday: 3, recallsToday: 2, claimed: {'recall2'});
      expect(qs.map((q) => q.id), ['xp30', 'combo5', 'recall2']);
      expect(qs[0].claimable, isTrue);
      expect(qs[1].completed, isFalse);
      expect(qs[1].progress, closeTo(0.6, 1e-9));
      expect(qs[2].claimable, isFalse, reason: 'already claimed');
    });
  });

  group('ranks', () {
    test('rank by total XP and progress to the next', () {
      expect(rankForXp(0).name, 'ผู้ฝึกหัด');
      expect(rankForXp(150).name, 'นักศึกษากฎหมาย');
      expect(rankForXp(99999).name, 'ผู้พิพากษาศาลฎีกา');
      expect(rankProgress(275), closeTo(0.5, 1e-9));
      expect(rankProgress(99999), 1);
    });
  });

  group('progress day roll-over', () {
    test('today counters reset on a new day, totals stay', () {
      final p = Progress(xp: 100)
        ..day = '2026-11-28'
        ..xpToday = 40
        ..lessonsToday = 3
        ..claimedQuests = {'xp30'};
      p.rollDay(DateTime(2026, 11, 29, 8));
      expect(p.xpToday, 0);
      expect(p.lessonsToday, 0);
      expect(p.claimedQuests, isEmpty);
      expect(p.xp, 100);
    });
    test('old saves without economy fields load with defaults', () {
      final p = Progress.fromJson({'xp': 12});
      expect(p.hearts, kMaxHearts);
      expect(p.coins, kStarterCoins);
      expect(p.lessons, isEmpty);
    });
  });
}

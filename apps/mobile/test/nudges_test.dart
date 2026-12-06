import 'package:flutter_test/flutter_test.dart';
import 'package:open_lawlingo_mobile/services/nudges.dart';

void main() {
  const cards = [('15', 'มาตรา 15 ...'), ('19', 'มาตรา 19 ...')];
  List<PlannedPush> plan({required DateTime now, bool studied = false, bool nudges = true, bool card = true}) => planPushes(
        now: now,
        hour: 20,
        studiedToday: studied,
        streak: 0,
        coachLine: 'วันนี้ต้องทบทวน 1 มาตรา',
        nudges: nudges,
        dailyCard: card,
        cards: cards,
      );

  test('first reminder is the coach; later days are ลอว์ลิง\'s cheeky lines', () {
    final p = plan(now: DateTime(2026, 11, 29, 9));
    final reminders = p.where((x) => x.id < 20).toList();
    expect(reminders.length, 7);
    expect(reminders.first.at, DateTime(2026, 11, 29, 20)); // today, nothing studied yet
    expect(reminders.first.body, 'วันนี้ต้องทบทวน 1 มาตรา');
    expect(reminders[1].title, kComeBackLines[0].$1);
    expect(reminders[6].at, DateTime(2026, 12, 5, 20));
  });

  test('studied today: the plan starts tomorrow', () {
    final p = plan(now: DateTime(2026, 11, 29, 9), studied: true);
    expect(p.firstWhere((x) => x.id == 1).at, DateTime(2026, 11, 30, 20));
  });

  test('nudges off: every day is the plain coach reminder', () {
    final p = plan(now: DateTime(2026, 11, 29, 9), nudges: false);
    expect(p.where((x) => x.id < 20).every((x) => x.body == 'วันนี้ต้องทบทวน 1 มาตรา'), isTrue);
  });

  test('flashcards: 12:15 daily, section on the front, answer hidden below a gap', () {
    final p = plan(now: DateTime(2026, 11, 29, 13));
    final f = p.where((x) => x.id >= 20).toList();
    expect(f.length, 7);
    expect(f.first.at, DateTime(2026, 11, 30, 12, 15)); // 12:15 already passed today
    expect(f.first.title, contains('มาตรา 15'));
    expect(f.first.body.indexOf('มาตรา 15 ...'), greaterThan(f.first.body.indexOf('\n\n\n')));
    expect(plan(now: DateTime(2026, 11, 29, 9), card: false).where((x) => x.id >= 20), isEmpty);
  });

  test('ids stay inside the set the scheduler clears', () {
    for (final x in plan(now: DateTime(2026, 11, 29, 9))) {
      expect(kPushIds, contains(x.id));
    }
  });
}

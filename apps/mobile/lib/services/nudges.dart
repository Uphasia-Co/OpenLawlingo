/// What the app pushes over the next week, planned again every time the app
/// opens or a lesson ends. Someone who studies every day only ever sees the
/// first, friendly coach reminder; someone who stays away gets ลอว์ลิง's
/// cheekier messages, one a day, escalating. Pure so it can be tested.
library;

class PlannedPush {
  final int id;
  final DateTime at;
  final String title;
  final String body;
  const PlannedPush(this.id, this.at, this.title, this.body);
}

/// ลอว์ลิง the monkey, missing you. Day 2, 3, 4… away (cycles after the last).
/// Legal jokes stay accurate: ม.21 consent, ม.61 five years for a missing person.
const kComeBackLines = <(String, String)>[
  ('ลอว์ลิงนั่งรออยู่นะ 🐒', 'เมื่อวานไม่เห็นหน้าเลย มาท่องกันแค่ 5 นาทีก็ยังดี'),
  ('กล้วยเริ่มงอมแล้วนะ 🍌', 'หายไปสองวันแล้ว ลอว์ลิงเฝ้ากล้วยให้อยู่ แต่ไม่รับปากว่าจะไม่แอบกิน 👀'),
  ('ผู้เยาว์ยังต้องขอความยินยอม…', 'แต่การกลับมาเรียนไม่ต้องขอใครเลยนะ 😉 (ม.21 แอบกระซิบ)'),
  ('มาตรากำลังหนีออกจากหัว 🏃', 'ที่เคยจำได้เริ่มเลือนแล้ว ทวนแค่บทเดียวก็ดึงกลับมาได้'),
  ('ลอว์ลิงเหงาแล้วนะ 🥺', 'ไม่มีใครมาท่องมาตราด้วยเลย แวะมาสักบทได้ไหม'),
  ('หายไปนานแบบนี้…', 'ถ้าหายครบห้าปี ศาลอาจสั่งให้เป็นคนสาบสูญได้นะ (ม.61) 😆 กลับมาก่อนเถอะ'),
];

/// The flashcard push: the section on the front, the statute text hidden
/// below a gap so the Lock Screen preview shows only the question; press and
/// hold the notification to see the answer.
PlannedPush flashcardPush(int id, DateTime at, String section, String text) => PlannedPush(
      id,
      at,
      'การ์ดมาตราประจำวัน 🃏 มาตรา $section',
      'มาตรานี้ว่าไว้ว่าอย่างไร? กดค้างเพื่อดูเฉลย 👇\n\n\n\n\n$text',
    );

/// Plan the next 7 days.
/// - Reminder at [hour]:00: today too if nothing studied yet and the hour is still ahead.
///   The first one is the coach's line; later ones are cheeky if [nudges] is on.
/// - Flashcard at 12:15 each day if [dailyCard] is on, cycling through [cards].
List<PlannedPush> planPushes({
  required DateTime now,
  required int hour,
  required bool studiedToday,
  required int streak,
  required String coachLine,
  required bool nudges,
  required bool dailyCard,
  required List<(String, String)> cards,
}) {
  final out = <PlannedPush>[];
  final today = DateTime(now.year, now.month, now.day);
  var first = DateTime(today.year, today.month, today.day, hour);
  if (studiedToday || !first.isAfter(now)) first = first.add(const Duration(days: 1));
  for (var i = 0; i < 7; i++) {
    final at = DateTime(first.year, first.month, first.day + i, hour);
    if (i == 0 || !nudges) {
      final title = streak >= 2 ? 'สตรีค $streak วันยังรออยู่ 🔥' : 'ลอว์ลิง · ถึงเวลาท่องมาตรา';
      out.add(PlannedPush(1 + i, at, title, coachLine));
    } else {
      final (t, b) = kComeBackLines[(i - 1) % kComeBackLines.length];
      out.add(PlannedPush(1 + i, at, t, b));
    }
  }
  if (dailyCard && cards.isNotEmpty) {
    var start = DateTime(today.year, today.month, today.day, 12, 15);
    if (!start.isAfter(now)) start = start.add(const Duration(days: 1));
    for (var i = 0; i < 7; i++) {
      final at = DateTime(start.year, start.month, start.day + i, 12, 15);
      final (k, text) = cards[i % cards.length];
      out.add(flashcardPush(20 + i, at, k, text));
    }
  }
  return out;
}

/// Every id the planner can use, so a new plan can clear the old one first.
const kPushIds = [1, 2, 3, 4, 5, 6, 7, 20, 21, 22, 23, 24, 25, 26];

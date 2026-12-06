/// Copied as-is from Speech Elephant (services/progress_service.dart).
/// Pure streak arithmetic, kept apart so it can be unit tested without a
/// device or a database. Days are compared by local calendar date.
class StreakLogic {
  static DateTime day(DateTime t) => DateTime(t.year, t.month, t.day);

  static String dayKey(DateTime t) {
    final d = day(t);
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static DateTime? parseDay(String? s) {
    if (s == null || s.isEmpty) return null;
    final p = s.split('-');
    if (p.length < 3) return null;
    final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2].substring(0, 2));
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// The streak the player sees today, before doing anything: an unbroken
  /// run that ended yesterday still counts, one that ended earlier is over.
  static int visible(int current, DateTime? lastActive, DateTime now) {
    if (lastActive == null) return 0;
    final gap = day(now).difference(day(lastActive)).inDays;
    return gap <= 1 ? current : 0;
  }

  /// Apply "the player finished a lesson now".
  static ({int current, int best, DateTime last}) touch({
    required int current,
    required int best,
    required DateTime? lastActive,
    required DateTime now,
  }) {
    final today = day(now);
    int next;
    if (lastActive == null) {
      next = 1;
    } else {
      final gap = today.difference(day(lastActive)).inDays;
      if (gap <= 0) {
        next = current == 0 ? 1 : current; // already counted today
      } else if (gap == 1) {
        next = current + 1;
      } else {
        next = 1;
      }
    }
    return (current: next, best: next > best ? next : best, last: today);
  }

  /// Rebuild a streak from a history of completion timestamps, for a device
  /// that has no record yet. Counts consecutive days ending today or yesterday.
  static ({int current, int best, DateTime? last}) fromHistory(Iterable<DateTime> completions, DateTime now) {
    final days = completions.map(day).toSet().toList()..sort();
    if (days.isEmpty) return (current: 0, best: 0, last: null);
    var best = 1, run = 1;
    for (var i = 1; i < days.length; i++) {
      run = days[i].difference(days[i - 1]).inDays == 1 ? run + 1 : 1;
      if (run > best) best = run;
    }
    final last = days.last;
    final current = day(now).difference(last).inDays <= 1 ? run : 0;
    return (current: current, best: best, last: last);
  }
}

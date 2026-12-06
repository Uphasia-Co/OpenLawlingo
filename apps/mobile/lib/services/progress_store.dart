import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../core/app_log.dart';
import '../core/streak.dart';
import '../game/mechanics.dart';

/// Per-section memory used by the coach (spaced repetition, Leitner boxes).
class SectionStat {
  int seen;
  int wrong;
  int box; // 0 = new/weak ... 4 = solid
  DateTime? due;

  SectionStat({this.seen = 0, this.wrong = 0, this.box = 0, this.due});

  factory SectionStat.fromJson(Map<String, dynamic> j) => SectionStat(
        seen: (j['seen'] as num?)?.toInt() ?? 0,
        wrong: (j['wrong'] as num?)?.toInt() ?? 0,
        box: (j['box'] as num?)?.toInt() ?? 0,
        due: DateTime.tryParse(j['due'] as String? ?? ''),
      );

  Map<String, dynamic> toJson() => {'seen': seen, 'wrong': wrong, 'box': box, if (due != null) 'due': due!.toIso8601String()};
}

/// Everything the player has earned. Stored on the phone first, mirrored to
/// Supabase (`progress` row + `attempts` log) when signed in.
class Progress {
  int xp;
  int bestCombo;
  Set<String> done; // unit ids cleared
  int streakCurrent;
  int streakBest;
  DateTime? lastActive;
  Map<String, SectionStat> sections;
  int reminderHour; // local hour for the daily push
  bool nudges; // cheeky "come back" pushes when away
  bool dailyCard; // a section flashcard push each day (shows on the Lock Screen)
  String outfit; // what ลอว์ลิง the monkey is wearing
  Set<String> outfits; // outfits bought with bananas
  Map<String, int> lessons; // unit id -> path nodes finished (0..3)
  int dailyGoal; // XP per day

  // Economy (see game/mechanics.dart)
  int hearts;
  DateTime? lastHeartAt;
  int coins;
  int streakFreezes;

  // Today's counters, reset when [day] changes
  String? day;
  int xpToday;
  int lessonsToday;
  int bestComboToday;
  int recallsToday;
  Set<String> claimedQuests;

  Progress({
    this.xp = 0,
    this.bestCombo = 0,
    Set<String>? done,
    this.streakCurrent = 0,
    this.streakBest = 0,
    this.lastActive,
    Map<String, SectionStat>? sections,
    this.reminderHour = 20,
    this.nudges = true,
    this.dailyCard = true,
    this.outfit = 'none',
    Set<String>? outfits,
    Map<String, int>? lessons,
    this.dailyGoal = 30,
    this.hearts = kMaxHearts,
    this.lastHeartAt,
    this.coins = kStarterCoins,
    this.streakFreezes = 0,
    this.day,
    this.xpToday = 0,
    this.lessonsToday = 0,
    this.bestComboToday = 0,
    this.recallsToday = 0,
    Set<String>? claimedQuests,
  })  : done = done ?? {},
        sections = sections ?? {},
        lessons = lessons ?? {},
        claimedQuests = claimedQuests ?? {},
        outfits = outfits ?? {'none'};

  /// Start a new day's counters if the date changed.
  void rollDay(DateTime now) {
    final today = StreakLogic.dayKey(now);
    if (day == today) return;
    day = today;
    xpToday = 0;
    lessonsToday = 0;
    bestComboToday = 0;
    recallsToday = 0;
    claimedQuests = {};
  }

  factory Progress.fromJson(Map<String, dynamic> j) => Progress(
        xp: (j['xp'] as num?)?.toInt() ?? 0,
        bestCombo: (j['best_combo'] as num?)?.toInt() ?? 0,
        done: ((j['done'] as List?) ?? const []).map((e) => e.toString()).toSet(),
        streakCurrent: (j['streak'] as num?)?.toInt() ?? 0,
        streakBest: (j['streak_best'] as num?)?.toInt() ?? 0,
        lastActive: StreakLogic.parseDay(j['last_day'] as String?),
        sections: ((j['sections'] as Map?) ?? const {})
            .map((k, v) => MapEntry(k.toString(), SectionStat.fromJson(Map<String, dynamic>.from(v as Map)))),
        reminderHour: (j['reminder_hour'] as num?)?.toInt() ?? 20,
        nudges: j['nudges'] as bool? ?? true,
        dailyCard: j['daily_card'] as bool? ?? true,
        outfit: j['outfit'] as String? ?? 'none',
        outfits: {'none', ...((j['outfits'] as List?) ?? const []).map((e) => e.toString())},
        lessons: ((j['lessons'] as Map?) ?? const {}).map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
        dailyGoal: (j['daily_goal'] as num?)?.toInt() ?? 30,
        hearts: (j['hearts'] as num?)?.toInt() ?? kMaxHearts,
        lastHeartAt: DateTime.tryParse(j['last_heart_at'] as String? ?? ''),
        coins: (j['coins'] as num?)?.toInt() ?? kStarterCoins,
        streakFreezes: (j['streak_freezes'] as num?)?.toInt() ?? 0,
        day: j['day'] as String?,
        xpToday: (j['xp_today'] as num?)?.toInt() ?? 0,
        lessonsToday: (j['lessons_today'] as num?)?.toInt() ?? 0,
        bestComboToday: (j['best_combo_today'] as num?)?.toInt() ?? 0,
        recallsToday: (j['recalls_today'] as num?)?.toInt() ?? 0,
        claimedQuests: ((j['claimed_quests'] as List?) ?? const []).map((e) => e.toString()).toSet(),
      );

  Map<String, dynamic> toJson() => {
        'xp': xp,
        'best_combo': bestCombo,
        'done': done.toList(),
        'streak': streakCurrent,
        'streak_best': streakBest,
        'last_day': lastActive == null ? null : StreakLogic.dayKey(lastActive!),
        'sections': sections.map((k, v) => MapEntry(k, v.toJson())),
        'reminder_hour': reminderHour,
        'nudges': nudges,
        'daily_card': dailyCard,
        'outfit': outfit,
        'outfits': outfits.toList(),
        'lessons': lessons,
        'daily_goal': dailyGoal,
        'hearts': hearts,
        if (lastHeartAt != null) 'last_heart_at': lastHeartAt!.toIso8601String(),
        'coins': coins,
        'streak_freezes': streakFreezes,
        'day': day,
        'xp_today': xpToday,
        'lessons_today': lessonsToday,
        'best_combo_today': bestComboToday,
        'recalls_today': recallsToday,
        'claimed_quests': claimedQuests.toList(),
      };
}

class ProgressStore {
  SupabaseClient? get _db => SupabaseConfig.isConfigured ? Supabase.instance.client : null;
  static String _key(String uid) => 'progress_$uid';

  Future<Progress> load(String uid, {bool guest = false}) async {
    final prefs = await SharedPreferences.getInstance();
    Progress local = Progress();
    final raw = prefs.getString(_key(uid));
    if (raw != null) {
      try {
        local = Progress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    final db = _db;
    if (db == null || guest) return local;
    try {
      final row = await db.from('progress').select().eq('user_id', uid).maybeSingle();
      if (row != null) {
        final remote = Progress.fromJson(Map<String, dynamic>.from(row['data'] as Map));
        // The phone that has played more wins.
        if (remote.xp > local.xp) return remote;
      }
    } catch (e) {
      appLog('progress pull failed: $e');
    }
    return local;
  }

  Future<void> save(String uid, Progress p, {bool guest = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(uid), jsonEncode(p.toJson()));
    final db = _db;
    if (db == null || guest) return;
    try {
      await db.from('progress').upsert({
        'user_id': uid,
        'xp': p.xp,
        'streak': p.streakCurrent,
        'data': p.toJson(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      appLog('progress push failed: $e');
    }
  }

  /// Everyone's total XP, best first (Supabase function `leaderboard`).
  /// Null when there is no account to rank (guest mode, offline, not configured).
  Future<List<LeaderRow>?> leaderboard({int limit = 50}) async {
    final db = _db;
    if (db == null) return null;
    try {
      final rows = await db.rpc('leaderboard', params: {'lim': limit}) as List;
      return rows.map((r) => LeaderRow.fromJson(Map<String, dynamic>.from(r as Map))).toList();
    } catch (e) {
      appLog('leaderboard failed: $e');
      return null;
    }
  }

  /// One answered question, for the weak-spot list and the cost sheet.
  Future<void> logAttempt(String uid, {required String section, required String mode, required bool correct, String? grader}) async {
    final db = _db;
    if (db == null) return;
    try {
      await db.from('attempts').insert({
        'user_id': uid,
        'section': section,
        'mode': mode,
        'correct': correct,
        'grader': grader,
      });
    } catch (e) {
      appLog('attempt log failed: $e');
    }
  }

  Future<void> forget(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(uid));
  }
}

/// One line of the leaderboard.
class LeaderRow {
  final int pos;
  final String name;
  final int xp;
  final String outfit;
  final bool me;
  const LeaderRow({required this.pos, required this.name, required this.xp, required this.outfit, required this.me});

  factory LeaderRow.fromJson(Map<String, dynamic> j) => LeaderRow(
        pos: (j['pos'] as num).toInt(),
        name: j['name'] as String? ?? 'ผู้เล่นนิรนาม',
        xp: (j['xp'] as num?)?.toInt() ?? 0,
        outfit: j['outfit'] as String? ?? 'none',
        me: j['me'] == true,
      );
}

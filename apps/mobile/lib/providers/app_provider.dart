import 'package:flutter/material.dart';

import '../core/streak.dart';
import '../game/mechanics.dart';
import '../game/questions.dart';
import '../models/content.dart';
import '../models/user_model.dart';
import '../services/ai/ai_router.dart';
import '../services/ai/gemma_service.dart';
import '../services/auth_service.dart';
import '../services/coach.dart';
import '../services/content_repo.dart';
import '../services/progress_store.dart';
import '../services/statute_service.dart';
import '../services/nudges.dart';
import '../game/paragraphs.dart';
import '../core/brand.dart';
import '../game/outfits.dart';

/// Path shape: two lessons clear a unit (unlocks the next), a third node is
/// the unit review.
const int kLessonsToClear = 2;
const int kNodesPerUnit = 3;

/// What a finished lesson changed, for the lesson-complete screen.
class LessonSummary {
  final int streak;
  final bool streakUp;
  final bool goalReached;
  final int xpToday;
  final int dailyGoal;
  final int coinsEarned;
  final bool heartBack;
  final Rank? rankUp;
  const LessonSummary({
    required this.streak,
    required this.streakUp,
    required this.goalReached,
    required this.xpToday,
    required this.dailyGoal,
    required this.coinsEarned,
    required this.heartBack,
    this.rankUp,
  });
}

/// App state. The auth half is Speech Elephant's AppProvider (login, sign-up,
/// reset, delete, sign-out) with the SE bug fixed: sign-up now loads progress
/// like login does. The rest is Lawlingo: content, path, XP, streak, hearts,
/// coins, quests, ranks, coach.
class AppProvider extends ChangeNotifier {
  final AuthService _auth = AuthService();
  final ContentRepo _content = ContentRepo();
  final ProgressStore _store = ProgressStore();
  final StatuteService statutes = StatuteService();
  final Coach coach = Coach();
  final AiRouter ai = AiRouter();
  GemmaService get gemma => ai.gemma;

  // ---- auth (from SE) ----
  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => _auth.isLoggedIn;
  bool get isGuest => currentUser?.guest == true;
  String? get lastAuthError => _auth.lastAuthError;
  bool get needsEmailConfirmation => _auth.needsEmailConfirmation;
  Future<bool> sendPasswordReset(String email) => _auth.sendPasswordReset(email);
  Future<bool> updatePassword(String password) => _auth.updatePassword(password);

  // ---- content ----
  ContentPack? _pack;
  ContentPack? get pack => _pack;

  // ---- progress ----
  Progress _progress = Progress();
  Progress get progress => _progress;
  int get xp => _progress.xp;
  int get level => levelOf(_progress.xp);
  int get coins => _progress.coins;
  int get streakFreezes => _progress.streakFreezes;
  Rank get rank => rankForXp(_progress.xp);
  double get rankProgressValue => rankProgress(_progress.xp);
  List<String> get reviewQueue => Coach.queue(_progress.sections, now: DateTime.now());
  int get dailyGoal => _progress.dailyGoal;
  int get xpToday => _today.xpToday;
  int lessonsDone(String unitId) => _progress.lessons[unitId] ?? 0;

  Progress get _today {
    _progress.rollDay(DateTime.now());
    return _progress;
  }

  /// The streak as it reads now. A run that ended yesterday still counts; one
  /// that ended the day before is kept if a streak freeze will cover the gap.
  int get streak {
    final now = DateTime.now();
    final raw = StreakLogic.visible(_progress.streakCurrent, _progress.lastActive, now);
    if (raw > 0) return raw;
    if (_progress.lastActive != null && _progress.streakFreezes > 0) {
      final gap = StreakLogic.day(now).difference(StreakLogic.day(_progress.lastActive!)).inDays;
      if (gap == 2) return _progress.streakCurrent;
    }
    return 0;
  }

  int get hearts => computeHearts(storedHearts: _progress.hearts, lastHeartAt: _progress.lastHeartAt, now: DateTime.now()).hearts;
  Duration? get nextHeartIn =>
      computeHearts(storedHearts: _progress.hearts, lastHeartAt: _progress.lastHeartAt, now: DateTime.now()).nextIn;

  List<DailyQuest> get quests {
    final t = _today;
    return buildDailyQuests(
      xpToday: t.xpToday,
      lessonsToday: t.lessonsToday,
      bestComboToday: t.bestComboToday,
      recallsToday: t.recallsToday,
      claimed: t.claimedQuests,
    );
  }

  Future<void> initialize() async {
    _auth.onChange = () async {
      await _loadProgress();
      notifyListeners();
    };
    await _auth.initialize();
    _pack = await _content.loadLocal();
    await coach.init();
    if (isLoggedIn) await _loadProgress();
    notifyListeners();
    if (isLoggedIn) planReminder();
    // Background: newer cards from the site, and the on-device model.
    _content.refresh(_pack!.version).then((p) {
      if (p != null) {
        _pack = p;
        notifyListeners();
      }
    });
    gemma.warmUp().then((_) => notifyListeners());
  }

  Future<void> _loadProgress() async {
    final u = currentUser;
    if (u == null) {
      _progress = Progress();
      return;
    }
    _progress = await _store.load(u.id, guest: u.guest);
  }

  Future<void> _afterSignIn() async {
    await _loadProgress();
    notifyListeners();
    planReminder();
  }

  Future<bool> login({required String email, required String password}) async {
    final ok = await _auth.login(email: email, password: password);
    if (ok) await _afterSignIn();
    return ok;
  }

  Future<bool> signUp({required String email, required String password, required String name}) async {
    final ok = await _auth.signUp(email: email, password: password, name: name);
    if (ok) await _afterSignIn();
    return ok;
  }

  Future<bool> startGuest() async {
    final ok = await _auth.startGuest();
    if (ok) await _afterSignIn();
    return ok;
  }

  Future<bool> deleteAccount() async {
    final uid = currentUser?.id;
    final ok = await _auth.deleteAccount();
    if (ok) {
      if (uid != null) await _store.forget(uid);
      _progress = Progress();
      notifyListeners();
    }
    return ok;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    _progress = Progress();
    notifyListeners();
  }

  // ---- game results ----

  /// One answered question: update the coach's memory and the server log.
  void recordAnswer(Question q, bool correct, {String? grader}) {
    final now = DateTime.now();
    if (q.kind == QKind.recall) _today.recallsToday += 1;
    for (final k in q.secs) {
      final s = _progress.sections.putIfAbsent(k, () => SectionStat());
      Coach.record(s, correct: correct, now: now);
      final u = currentUser;
      if (u != null && !u.guest) {
        _store.logAttempt(u.id, section: k, mode: q.kind.name, correct: correct, grader: grader);
      }
    }
  }

  /// The leaderboard; null for guests (they are not ranked).
  Future<List<LeaderRow>?> leaderboard() async {
    final u = currentUser;
    if (u == null || u.guest) return null;
    await _save(); // make sure my latest XP is on the board
    return _store.leaderboard();
  }

  /// A section counts as remembered when the coach's last result for it was right
  /// (Leitner box 1 or higher; a wrong answer or "ยังจำไม่ได้" puts it back to 0).
  bool knows(String k) => (_progress.sections[k]?.box ?? 0) >= 1;
  int get knownCount => _pack?.allCards.where((c) => knows(c.k)).length ?? 0;

  // ---- ลอว์ลิง's wardrobe ----
  String get outfit => _progress.outfit;
  Set<String> get outfits => _progress.outfits;

  /// Buy (and put on) an outfit. False if there are not enough bananas.
  Future<bool> buyOutfit(String id) async {
    final o = outfitById(id);
    if (!_progress.outfits.contains(id)) {
      if (_progress.coins < o.price) return false;
      _progress
        ..coins -= o.price
        ..outfits.add(id);
    }
    _progress.outfit = id;
    await _save();
    notifyListeners();
    return true;
  }

  Future<void> wearOutfit(String id) async {
    if (!_progress.outfits.contains(id)) return;
    _progress.outfit = id;
    await _save();
    notifyListeners();
  }

  /// A flashcard marked "จำได้แล้ว" or "ยังจำไม่ได้": same coach memory as a question.
  void recordFlashcard(String k, bool knew) {
    final now = DateTime.now();
    final s = _progress.sections.putIfAbsent(k, () => SectionStat());
    Coach.record(s, correct: knew, now: now);
    final u = currentUser;
    if (u != null && !u.guest) _store.logAttempt(u.id, section: k, mode: 'flashcard', correct: knew);
    _save();
    notifyListeners();
  }

  /// A wrong answer costs one of the player's hearts (they refill over time).
  void loseHeart() {
    final now = DateTime.now();
    final h = computeHearts(storedHearts: _progress.hearts, lastHeartAt: _progress.lastHeartAt, now: now);
    _progress
      ..hearts = (h.hearts - 1).clamp(0, kMaxHearts)
      ..lastHeartAt = h.hearts >= kMaxHearts ? now : (h.lastHeartAt ?? now);
    notifyListeners();
  }

  /// A cleared lesson: bank XP and coins, count the day, move along the path,
  /// re-plan the reminder. [node] is the path node played (0, 1 = lessons,
  /// 2 = unit review); replaying a finished node does not move the path.
  /// A coach review gives one heart back.
  Future<LessonSummary> finishLesson({
    required String unitId,
    required int gained,
    required int bestCombo,
    int node = -1,
  }) async {
    final now = DateTime.now();
    final t = _today;
    final streakBefore = streak;
    final goalBefore = t.xpToday >= t.dailyGoal;
    final rankBefore = rank;

    // A streak freeze covers exactly one missed day.
    if (_progress.lastActive != null && _progress.streakFreezes > 0) {
      final gap = StreakLogic.day(now).difference(StreakLogic.day(_progress.lastActive!)).inDays;
      if (gap == 2) {
        _progress
          ..streakFreezes -= 1
          ..lastActive = StreakLogic.day(now).subtract(const Duration(days: 1));
      }
    }
    final s = StreakLogic.touch(
      current: _progress.streakCurrent,
      best: _progress.streakBest,
      lastActive: _progress.lastActive,
      now: now,
    );
    _progress
      ..xp += gained
      ..coins += kLessonClearCoins
      ..bestCombo = bestCombo > _progress.bestCombo ? bestCombo : _progress.bestCombo
      ..streakCurrent = s.current
      ..streakBest = s.best
      ..lastActive = s.last;
    t
      ..xpToday += gained
      ..lessonsToday += 1
      ..bestComboToday = bestCombo > t.bestComboToday ? bestCombo : t.bestComboToday;

    var heartBack = false;
    if (unitId == 'review') {
      final h = computeHearts(storedHearts: _progress.hearts, lastHeartAt: _progress.lastHeartAt, now: now);
      if (h.hearts < kMaxHearts) {
        _progress
          ..hearts = h.hearts + 1
          ..lastHeartAt = h.hearts + 1 >= kMaxHearts ? null : h.lastHeartAt;
        heartBack = true;
      }
    } else {
      final done = _progress.lessons[unitId] ?? 0;
      if (node == done) _progress.lessons[unitId] = done + 1;
      if ((_progress.lessons[unitId] ?? 0) >= kLessonsToClear) _progress.done.add(unitId);
    }
    await _save();
    await planReminder();
    notifyListeners();
    final rankNow = rank;
    return LessonSummary(
      streak: streak,
      streakUp: streak > streakBefore,
      goalReached: !goalBefore && t.xpToday >= t.dailyGoal,
      xpToday: t.xpToday,
      dailyGoal: t.dailyGoal,
      coinsEarned: kLessonClearCoins,
      heartBack: heartBack,
      rankUp: rankNow.minXp > rankBefore.minXp ? rankNow : null,
    );
  }

  /// A lost lesson still keeps what the coach learned about weak sections.
  Future<void> saveMemoryOnly() async {
    await _save();
    notifyListeners();
  }

  Future<bool> claimQuest(String id) async {
    final q = quests.where((x) => x.id == id).firstOrNull;
    if (q == null || !q.claimable) return false;
    _today.claimedQuests.add(id);
    _progress.coins += q.reward;
    await _save();
    notifyListeners();
    return true;
  }

  Future<bool> refillHearts() async {
    if (hearts >= kMaxHearts || _progress.coins < kHeartRefillCost) return false;
    _progress
      ..coins -= kHeartRefillCost
      ..hearts = kMaxHearts
      ..lastHeartAt = null;
    await _save();
    notifyListeners();
    return true;
  }

  Future<bool> buyStreakFreeze() async {
    if (_progress.streakFreezes >= kMaxStreakFreezes || _progress.coins < kStreakFreezeCost) return false;
    _progress
      ..coins -= kStreakFreezeCost
      ..streakFreezes += 1;
    await _save();
    notifyListeners();
    return true;
  }

  Future<void> setDailyGoal(int xp) async {
    _progress.dailyGoal = xp;
    await _save();
    notifyListeners();
  }

  Future<void> _save() async {
    final u = currentUser;
    if (u != null) await _store.save(u.id, _progress, guest: u.guest);
  }

  Future<void> planReminder() async {
    final p = _pack;
    if (p == null || currentUser == null) return;
    final now = DateTime.now();
    final t = _today;
    await coach.schedulePlan(planPushes(
      now: now,
      hour: _progress.reminderHour,
      studiedToday: t.xpToday > 0,
      streak: streak,
      coachLine: Coach.headline(reviewQueue, p),
      nudges: _progress.nudges,
      dailyCard: _progress.dailyCard,
      cards: _progress.dailyCard ? await flashcardsFor(7, now) : const [],
    ));
  }

  /// Sections for the daily flashcard: the coach's review queue first, then the
  /// rest of the pack, rotated by date so each day brings a different card.
  /// Back side = the statute text (paragraphs kept, Arabic digits), else the card's core.
  Future<List<(String, String)>> flashcardsFor(int n, DateTime now) async {
    final p = _pack;
    if (p == null) return const [];
    final queue = reviewQueue;
    final rest = p.allCards.map((c) => c.k).where((k) => !queue.contains(k)).toList();
    final shift = rest.isEmpty ? 0 : now.difference(DateTime(now.year)).inDays % rest.length;
    final keys = [...queue, ...rest.sublist(shift), ...rest.sublist(0, shift)].take(n);
    final out = <(String, String)>[];
    for (final k in keys) {
      final st = await statutes.get(p.law, k);
      final text = st != null ? arabic(layoutStatute(k, st.text)) : (p.card(k)?.core.replaceAll(' · ', '\n') ?? '');
      if (text.isNotEmpty) out.add((k, text));
    }
    return out;
  }

  Future<void> setNudges(bool on) async {
    _progress.nudges = on;
    if (on) await coach.askPermission();
    await _save();
    await planReminder();
    notifyListeners();
  }

  Future<void> setDailyCard(bool on) async {
    _progress.dailyCard = on;
    if (on) await coach.askPermission();
    await _save();
    await planReminder();
    notifyListeners();
  }

  /// Try it now: one flashcard and one of ลอว์ลิง's come-back lines, a few seconds apart.
  Future<void> sendTestPushes() async {
    await coach.askPermission();
    final cards = await flashcardsFor(1, DateTime.now());
    final (t, b) = kComeBackLines[DateTime.now().second % kComeBackLines.length];
    await coach.sendSoon([
      if (cards.isNotEmpty) flashcardPush(1, DateTime.now(), cards.first.$1, cards.first.$2),
      PlannedPush(2, DateTime.now(), t, b),
    ]);
  }

  Future<void> setReminderHour(int hour) async {
    _progress.reminderHour = hour;
    await coach.askPermission();
    await _save();
    await planReminder();
    notifyListeners();
  }

  /// Where the player is on the path: the first node not yet finished.
  ({int unit, int node}) get pathPosition {
    final p = _pack;
    if (p == null) return (unit: 0, node: 0);
    for (var i = 0; i < p.units.length; i++) {
      final d = lessonsDone(p.units[i].id);
      if (d < kNodesPerUnit) return (unit: i, node: d);
    }
    return (unit: p.units.length, node: 0);
  }

  /// Unit is open when it is the first one or the previous one is cleared.
  bool unitOpen(int index) {
    final p = _pack;
    if (p == null || index == 0) return true;
    return _progress.done.contains(p.units[index - 1].id) || _progress.done.contains(p.units[index].id);
  }
}

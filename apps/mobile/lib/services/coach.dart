import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/app_log.dart';
import '../models/content.dart';
import 'progress_store.dart';
import 'nudges.dart';

/// The part of Lawlingo that acts without being asked:
///  1. after every answer it moves the section between Leitner boxes and sets
///     when it is due again (spaced repetition);
///  2. it builds today's review queue from what is due and what is weakest;
///  3. it schedules tomorrow's reminder, naming the weakest section.
/// Card generation for weak sections lives in AiRouter.makeCloze.
class Coach {
  static const _intervals = [0, 1, 3, 7, 16]; // days per box

  /// Record one answer. Pure, so it is unit tested.
  static SectionStat record(SectionStat s, {required bool correct, required DateTime now}) {
    s.seen += 1;
    if (correct) {
      s.box = (s.box + 1).clamp(0, _intervals.length - 1);
    } else {
      s.wrong += 1;
      s.box = 0;
    }
    final days = _intervals[s.box];
    s.due = DateTime(now.year, now.month, now.day).add(Duration(days: days == 0 ? 0 : days));
    return s;
  }

  /// Sections to review now: due ones first, then most-missed. At most [max].
  static List<String> queue(Map<String, SectionStat> stats, {required DateTime now, int max = 6}) {
    final today = DateTime(now.year, now.month, now.day);
    final due = stats.entries.where((e) => e.value.due == null || !e.value.due!.isAfter(today)).toList();
    due.sort((a, b) {
      final byBox = a.value.box.compareTo(b.value.box);
      if (byBox != 0) return byBox;
      return b.value.wrong.compareTo(a.value.wrong);
    });
    return due.where((e) => e.value.wrong > 0 || e.value.box < 2).take(max).map((e) => e.key).toList();
  }

  /// One line for the home screen and the reminder.
  static String headline(List<String> queue, ContentPack pack) {
    if (queue.isEmpty) return 'วันนี้ไม่มีมาตราค้างทบทวน เล่นบทใหม่ได้เลย';
    final first = pack.card(queue.first);
    final what = first == null ? 'มาตรา ${queue.first}' : 'มาตรา ${first.k}';
    return 'วันนี้ต้องทบทวน ${queue.length} มาตรา เริ่มที่ $what';
  }

  final FlutterLocalNotificationsPlugin _n = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (kIsWeb || _ready) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Bangkok'));
      await _n.initialize(
        settings: const InitializationSettings(
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      appLog('notifications unavailable: $e');
    }
  }

  Future<bool> askPermission() async {
    if (!_ready) return false;
    final ios = _n.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
  }

  /// Replace the week's pushes with [plan] (see services/nudges.dart).
  Future<void> schedulePlan(List<PlannedPush> plan) async {
    if (!_ready) return;
    try {
      for (final id in kPushIds) {
        await _n.cancel(id: id);
      }
      for (final p in plan) {
        await _n.zonedSchedule(
          id: p.id,
          title: p.title,
          body: p.body,
          scheduledDate: tz.TZDateTime(tz.local, p.at.year, p.at.month, p.at.day, p.at.hour, p.at.minute),
          notificationDetails: const NotificationDetails(iOS: DarwinNotificationDetails()),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      appLog('schedule failed: $e');
    }
  }

  /// For trying it out (and for the pitch): these pushes [seconds] apart from now.
  Future<void> sendSoon(List<PlannedPush> pushes, {int seconds = 5}) async {
    if (!_ready) return;
    try {
      var at = tz.TZDateTime.now(tz.local);
      for (final p in pushes) {
        at = at.add(Duration(seconds: seconds));
        await _n.zonedSchedule(
          id: 90 + p.id % 10,
          title: p.title,
          body: p.body,
          scheduledDate: at,
          notificationDetails: const NotificationDetails(iOS: DarwinNotificationDetails()),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      appLog('test push failed: $e');
    }
  }
}

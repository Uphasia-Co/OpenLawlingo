import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Debug-only logging for the app.
///
/// Replaces the bare `print` calls that used to reach the device log in
/// release builds (including, at one point, a whole patient record). In
/// release mode nothing is emitted; in debug mode the message goes to the
/// developer log, which shows up in `flutter run` and DevTools.
void appLog(Object? message, {String name = 'lawlingo'}) {
  if (!kDebugMode) return;
  developer.log(message.toString(), name: name);
}

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import '../core/app_log.dart';

/// Answer feedback: a short tone plus a haptic tap. Tones are generated for
/// this app (assets/sounds) and play on the ambient channel, so the phone's
/// silent switch still mutes them.
class Sfx {
  static final Sfx _i = Sfx._();
  factory Sfx() => _i;
  Sfx._();

  final AudioPlayer _player = AudioPlayer();
  bool enabled = true;

  Future<void> _play(String file) async {
    if (!enabled) return;
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/$file'), volume: 0.7);
    } catch (e) {
      appLog('sfx failed: $e');
    }
  }

  void tap() => HapticFeedback.selectionClick();

  void correct() {
    HapticFeedback.lightImpact();
    _play('correct.wav');
  }

  void wrong() {
    HapticFeedback.heavyImpact();
    _play('wrong.wav');
  }

  void finish() {
    HapticFeedback.mediumImpact();
    _play('finish.wav');
  }
}

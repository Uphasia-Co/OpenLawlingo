import 'package:flutter_test/flutter_test.dart';
import 'package:open_lawlingo_mobile/services/progress_store.dart';

void main() {
  test('leaderboard rows parse from the Supabase function', () {
    final r = LeaderRow.fromJson({'pos': 2, 'name': 'ต้น', 'xp': 145, 'outfit': 'lanna_purple', 'me': true});
    expect(r.pos, 2);
    expect(r.name, 'ต้น');
    expect(r.xp, 145);
    expect(r.outfit, 'lanna_purple');
    expect(r.me, isTrue);
    final blank = LeaderRow.fromJson({'pos': 1});
    expect(blank.name, 'ผู้เล่นนิรนาม');
    expect(blank.outfit, 'none');
    expect(blank.me, isFalse);
  });
}

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../core/app_log.dart';
import '../models/content.dart';

/// Real statute text from law.uphasia.com/api/section (source: krisdika),
/// cached on the phone after the first read.
class StatuteService {
  final http.Client _http;
  StatuteService({http.Client? client}) : _http = client ?? http.Client();

  static String _key(String law, String section) => 'statute_${law}_$section';

  Future<Statute?> get(String law, String section) async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_key(law, section));
    if (cached != null) {
      try {
        return Statute.fromJson(jsonDecode(cached) as Map<String, dynamic>);
      } catch (_) {}
    }
    try {
      final uri = Uri.parse('${AppConfig.lawBase}/api/section').replace(queryParameters: {'law': law, 'section': section});
      final res = await _http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final s = Statute.fromJson(json);
      await prefs.setString(_key(law, section), jsonEncode(s.toJson()));
      return s;
    } catch (e) {
      appLog('section $law/$section unreachable: $e');
      return null;
    }
  }
}

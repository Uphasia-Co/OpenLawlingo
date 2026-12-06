import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../core/app_log.dart';
import '../models/content.dart';

/// Loads the จำมาตรา pack from law.uphasia.com/api/lawlingo.
///
/// Order: the copy cached from the last live fetch, else the snapshot bundled
/// at build time (so the first launch works offline or outside TH/SG, where
/// law.uphasia.com is geo-blocked). Then a live fetch replaces it whenever the
/// site's version hash changes.
class ContentRepo {
  static const _cacheKey = 'lawlingo_pack_v1';
  static const snapshotAsset = 'assets/content/lawlingo_snapshot.json';

  final http.Client _http;
  ContentRepo({http.Client? client}) : _http = client ?? http.Client();

  Future<ContentPack> loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_cacheKey);
      if (cached != null) {
        return ContentPack.fromJson(jsonDecode(cached) as Map<String, dynamic>, source: 'cache');
      }
    } catch (e) {
      appLog('content cache unreadable: $e');
    }
    final raw = await rootBundle.loadString(snapshotAsset);
    return ContentPack.fromJson(jsonDecode(raw) as Map<String, dynamic>, source: 'bundled');
  }

  /// Returns a newer pack from the site, or null if unchanged or unreachable.
  Future<ContentPack?> refresh(String currentVersion) async {
    try {
      final res = await _http
          .get(Uri.parse('${AppConfig.lawBase}/api/lawlingo'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        appLog('lawlingo api HTTP ${res.statusCode}');
        return null;
      }
      final body = utf8.decode(res.bodyBytes);
      final json = jsonDecode(body) as Map<String, dynamic>;
      final pack = ContentPack.fromJson(json, source: 'live');
      if (pack.units.isEmpty) return null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, body);
      return pack.version == currentVersion ? null : pack;
    } catch (e) {
      appLog('lawlingo api unreachable: $e');
      return null;
    }
  }
}

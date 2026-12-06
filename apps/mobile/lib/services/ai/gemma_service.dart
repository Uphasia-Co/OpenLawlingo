import 'package:flutter/foundation.dart';
import 'package:flutter_gemma/flutter_gemma.dart';

import '../../config/app_config.dart';
import '../../core/app_log.dart';

enum GemmaState { off, loading, ready, failed }

/// Gemma 4 E2B (Google) running on the phone through flutter_gemma/LiteRT-LM.
/// The model file ships inside the app bundle (CI adds it), is used in place
/// (no copy), nothing is downloaded, and every call costs ฿0 offline.
class GemmaService {
  static final GemmaService _i = GemmaService._();
  factory GemmaService() => _i;
  GemmaService._();

  GemmaState state = GemmaState.off;
  String? error;
  InferenceModel? _model;
  Future<void>? _loading;

  bool get ready => state == GemmaState.ready;

  /// Load once, in the background. Safe to call many times.
  Future<void> warmUp() => _loading ??= _load();

  Future<void> _load() async {
    if (kIsWeb || AppConfig.gemmaFile.isEmpty) {
      state = GemmaState.off;
      return;
    }
    state = GemmaState.loading;
    try {
      // Registers the bundled file by path; throws if this build has no model.
      await FlutterGemma.installModel(modelType: ModelType.gemmaIt, fileType: ModelFileType.litertlm)
          .fromBundled(AppConfig.gemmaFile)
          .install();
    } catch (e) {
      state = GemmaState.off;
      appLog('Gemma: no bundled model in this build ($e)');
      return;
    }
    try {
      _model = await FlutterGemma.getActiveModel(maxTokens: 1024, preferredBackend: PreferredBackend.gpu);
      state = GemmaState.ready;
    } catch (e) {
      error = e.toString();
      state = GemmaState.failed;
      appLog('Gemma failed to load: $e');
    }
  }

  /// One short, low-temperature answer. Returns null if Gemma isn't usable.
  Future<String?> ask(String prompt, {Duration timeout = const Duration(seconds: 25)}) async {
    if (!ready || _model == null) return null;
    InferenceModelSession? s;
    try {
      s = await _model!.createSession(temperature: 0.1, topK: 1, randomSeed: 7);
      await s.addQueryChunk(Message.text(text: prompt, isUser: true));
      return (await s.getResponse().timeout(timeout)).trim();
    } catch (e) {
      appLog('Gemma ask failed: $e');
      return null;
    } finally {
      try {
        await s?.close();
      } catch (_) {}
    }
  }
}

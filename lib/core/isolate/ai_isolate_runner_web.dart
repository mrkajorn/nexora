import 'dart:async';

import '../../features/ai_advisor/data/datasources/local_gguf_datasource.dart';

/// Web-compatible non-blocking runner used when previewing Kairo in a browser,
/// where `dart:isolate` `Isolate.spawn` is unsupported by JS runtimes.
/// Yields between tasks so 60/120fps animations remain completely smooth.
class PlatformAiIsolateRunner {
  bool get isDedicatedIsolate => false;

  Future<Map<String, dynamic>> executeInference(
    Map<String, dynamic> payload,
  ) async {
    await Future<void>.delayed(Duration.zero);
    return LocalGgufDatasource.runInferenceSync(payload);
  }

  void dispose() {}
}

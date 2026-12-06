import 'dart:async';
import 'dart:isolate';

import '../../features/ai_advisor/data/datasources/local_gguf_datasource.dart';

/// Native Desktop & Mobile (Windows, macOS, iOS, Android) Background Isolate Runner.
///
/// Spawns a persistent dedicated `Isolate` (`KairoOnDeviceAiIsolate`) so heavy
/// OHLCV preprocessing and `llama_cpp_dart` / `fllama` GGUF token generation
/// NEVER block Flutter's 60/120fps raster or UI threads.
class PlatformAiIsolateRunner {
  Isolate? _workerIsolate;
  SendPort? _workerSendPort;
  ReceivePort? _hostReceivePort;
  Future<void>? _bootingFuture;
  int _nextRequestId = 0;

  final Map<int, Completer<Map<String, dynamic>>> _pending =
      <int, Completer<Map<String, dynamic>>>{};

  bool get isDedicatedIsolate => true;

  Future<void> _ensureBooted() async {
    if (_workerSendPort != null) return;
    if (_bootingFuture != null) {
      await _bootingFuture;
      return;
    }

    final bootCompleter = Completer<void>();
    _bootingFuture = bootCompleter.future;

    final receivePort = ReceivePort('KairoHostReceivePort');
    _hostReceivePort = receivePort;

    receivePort.listen((dynamic message) {
      if (message is SendPort) {
        _workerSendPort = message;
        if (!bootCompleter.isCompleted) {
          bootCompleter.complete();
        }
        return;
      }

      if (message is Map<String, dynamic>) {
        final id = message['id'] as int;
        final completer = _pending.remove(id);
        if (completer == null) return;

        final error = message['error'] as String?;
        if (error != null) {
          completer.completeError(StateError(error));
        } else {
          completer.complete(
            (message['result'] as Map<dynamic, dynamic>)
                .cast<String, dynamic>(),
          );
        }
      }
    });

    _workerIsolate = await Isolate.spawn<SendPort>(
      _kairoWorkerEntryPoint,
      receivePort.sendPort,
      debugName: 'KairoOnDeviceAiIsolate',
    );

    await bootCompleter.future;
  }

  Future<Map<String, dynamic>> executeInference(
    Map<String, dynamic> payload,
  ) async {
    await _ensureBooted();
    final requestId = ++_nextRequestId;
    final completer = Completer<Map<String, dynamic>>();
    _pending[requestId] = completer;

    _workerSendPort!.send(<String, dynamic>{
      'id': requestId,
      'payload': payload,
    });

    return completer.future;
  }

  void dispose() {
    _hostReceivePort?.close();
    _workerIsolate?.kill(priority: Isolate.immediate);
    _workerIsolate = null;
    _workerSendPort = null;
    _bootingFuture = null;
    for (final completer in _pending.values) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('AI Isolate disposed'));
      }
    }
    _pending.clear();
  }
}

/// Top-level isolate entry point — shares ZERO mutable memory with the UI thread.
void _kairoWorkerEntryPoint(SendPort hostSendPort) {
  final workerReceivePort = ReceivePort('KairoWorkerReceivePort');
  hostSendPort.send(workerReceivePort.sendPort);

  workerReceivePort.listen((dynamic envelope) {
    if (envelope is! Map<String, dynamic>) return;
    final id = envelope['id'] as int;
    final payload = (envelope['payload'] as Map<dynamic, dynamic>)
        .cast<String, dynamic>();

    try {
      final result = LocalGgufDatasource.runInferenceSync(payload);
      hostSendPort.send(<String, dynamic>{
        'id': id,
        'result': result,
      });
    } catch (e) {
      hostSendPort.send(<String, dynamic>{
        'id': id,
        'error': e.toString(),
      });
    }
  });
}

import 'dart:async';

import 'package:domain/domain.dart';

typedef StartTimer = Timer Function(Duration delay, void Function() run);

final class QueueRunner {
  QueueRunner({required this.queue, StartTimer? startTimer}) : _startTimer = startTimer ?? Timer.new;

  final OperationQueue queue;
  final StartTimer _startTimer;
  Timer? _retry;
  var _failures = 0;
  var _stopped = false;

  int get failures => _failures;

  bool get retryScheduled => _retry?.isActive ?? false;

  Future<void> start() {
    _stopped = false;
    return nudge();
  }

  Future<void> nudge() {
    _failures = 0;
    return _run();
  }

  void stop() {
    _stopped = true;
    _retry?.cancel();
    _retry = null;
  }

  Future<void> _run() async {
    if (_stopped) return;
    _retry?.cancel();
    _retry = null;
    await queue.send();
    final waiting = (await queue.watchQueue().first).any((operation) => operation.isWaiting);
    if (_stopped) return;
    if (!waiting) {
      _failures = 0;
      return;
    }
    _failures++;
    _retry = _startTimer(retryDelay(_failures), () => unawaited(_run()));
  }
}

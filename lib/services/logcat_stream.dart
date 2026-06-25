import 'dart:async';
import 'dart:convert';
import 'dart:io';

class LogcatStream {
  final String serial;
  Process? _process;
  StreamSubscription? _subscription;
  StreamSubscription? _stderrSub;
  final _controller = StreamController<String>.broadcast();
  bool _isRunning = false;
  bool _paused = false;

  bool get isRunning => _isRunning;

  Stream<String> get stream => _controller.stream;

  LogcatStream(this.serial);

  Future<void> start({List<int> pids = const [], String? tag}) async {
    await stop();
    _isRunning = true;

    final args = ['-s', serial, 'logcat', '-v', 'threadtime'];
    for (final pid in pids) {
      args.addAll(['--pid', pid.toString()]);
    }
    if (tag != null && tag.isNotEmpty) {
      args.addAll(['-s', tag]);
    }

    try {
      _process = await Process.start('adb', args);

      _subscription = _process!.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
            (line) {
              if (!_paused) {
                _controller.add(line);
              }
            },
            onError: (e) => _controller.addError('stdout error: $e'),
          );

      _stderrSub = _process!.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
            (line) {
              if (line.isNotEmpty) {
                _controller.addError('stderr: $line');
              }
            },
          );
    } catch (e) {
      _isRunning = false;
      _controller.addError('Failed to start logcat: $e');
    }
  }

  void setPaused(bool paused) {
    _paused = paused;
  }

  bool get isPaused => _paused;

  Future<void> stop() async {
    _isRunning = false;
    _paused = false;
    await _subscription?.cancel();
    await _stderrSub?.cancel();
    _subscription = null;
    _stderrSub = null;
    _process?.kill();
    _process = null;
  }

  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }
}

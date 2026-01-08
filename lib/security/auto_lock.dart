import 'dart:async';
import 'session_key.dart';

class AutoLock {
  static Timer? _timer;

  static void start({Duration timeout = const Duration(minutes: 3)}) {
    stop();
    _timer = Timer(timeout, () {
      SessionKey.key = null;
    });
  }

  static void reset() {
    start();
  }

  static void stop() {
    _timer?.cancel();
    _timer = null;
  }
}

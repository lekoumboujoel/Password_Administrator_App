import 'dart:async';
import 'package:flutter/services.dart';

class SecureClipboard {
  static Timer? _timer;

  static Future<void> copy(String text,
      {Duration duration = const Duration(seconds: 30)}) async {
    await Clipboard.setData(ClipboardData(text: text));

    _timer?.cancel();
    _timer = Timer(duration, () {
      Clipboard.setData(const ClipboardData(text: ""));
    });
  }
}

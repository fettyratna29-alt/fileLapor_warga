import 'dart:io';
import 'package:flutter/foundation.dart';

class AppConfig {
  // The base URL pointing to the Laravel API.
  // - Web (Chrome): pakai localhost langsung
  // - Android Physical Device: pakai localhost via `adb reverse tcp:8000 tcp:8000`
  //   (tunnels USB → laptop, tidak perlu WiFi sama sekali)
  static String get baseUrl {
    if (kIsWeb) {
      return "http://localhost:8000/api";
    }
    // Android (emulator & physical): pakai localhost via adb reverse
    // Jalankan dulu: adb reverse tcp:8000 tcp:8000
    return "http://localhost:8000/api";
  }
}

import 'package:flutter/foundation.dart';

/// Where the backend runs. Change it without touching the code:
/// flutter run --dart-define=BASE_URL=http://192.168.1.10:8080
class AppConfig {
  static const String _fromCommand = String.fromEnvironment('BASE_URL');

  static String get baseUrl {
    if (_fromCommand.isNotEmpty) return _fromCommand;
    // Inside the Android emulator, 10.0.2.2 is the computer itself
    return kIsWeb ? 'http://localhost:8080' : 'http://10.0.2.2:8080';
  }

  static const int pageSize = 20;
}

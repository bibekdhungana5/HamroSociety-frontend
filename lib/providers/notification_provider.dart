import 'package:flutter/foundation.dart';

import '../services/api_client.dart';
import '../services/notification_service.dart';

/// The number on the bell.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider(this._service);

  final NotificationService _service;
  int unread = 0;

  Future<void> refresh() async {
    try {
      unread = await _service.unreadCount();
      notifyListeners();
    } on ApiException {
      // The badge is only extra information, so the old number stays
    }
  }
}

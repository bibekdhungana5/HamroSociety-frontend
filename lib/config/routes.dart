import 'package:material_ui/material_ui.dart';

final navigatorKey = GlobalKey<NavigatorState>();

/// Opens a screen on top of the current one.
Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

void backToFirstPage() => navigatorKey.currentState?.popUntil((route) => route.isFirst);

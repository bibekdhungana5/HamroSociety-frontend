import 'package:intl/intl.dart';

final _whole = NumberFormat('#,##,##0', 'en_IN');
final _decimal = NumberFormat('#,##,##0.00', 'en_IN');

/// Rs. 1,500 or Rs. 1,500.50
String money(num value) => 'Rs. ${(value == value.roundToDouble() ? _whole : _decimal).format(value)}';

String day(DateTime? date) => date == null ? '-' : DateFormat('d MMM yyyy').format(date);

String dayTime(DateTime? date) => date == null ? '-' : DateFormat('d MMM yyyy, h:mm a').format(date);

/// The date format the backend expects.
String isoDay(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

String timeAgo(DateTime? date) {
  if (date == null) return '';
  final gap = DateTime.now().difference(date);
  if (gap.inMinutes < 1) return 'Just now';
  if (gap.inMinutes < 60) return '${gap.inMinutes} min ago';
  if (gap.inHours < 24) return '${gap.inHours} h ago';
  if (gap.inDays < 7) return gap.inDays == 1 ? 'Yesterday' : '${gap.inDays} days ago';
  return day(date);
}

const _labels = {
  'ESEWA': 'eSewa',
  'RESIDENTIAL_SOCIETY': 'Residential society',
  'TOL_DEVELOPMENT_ORG': 'Tol development organization',
  'PRE_REGISTERED': 'Not logged in yet',
  'VOTING_OPEN': 'Voting open',
};

/// IN_PROGRESS -> In progress
String label(String? value) {
  if (value == null || value.isEmpty) return '-';
  final known = _labels[value];
  if (known != null) return known;
  final text = value.replaceAll('_', ' ').toLowerCase();
  return text[0].toUpperCase() + text.substring(1);
}

/// For text fields: 1500.0 -> 1500, 1500.5 -> 1500.50
String plainAmount(double value) => value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(2);

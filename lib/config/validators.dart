/// The same rules as the backend, so most mistakes are shown before sending.
String? required(String? value) => (value ?? '').trim().isEmpty ? 'This is required' : null;

String? phone(String? value) {
  final digits = (value ?? '').replaceAll(RegExp(r'[\s()-]'), '').replaceFirst(RegExp(r'^(\+|00)?977(?=\d{10}$)'), '');
  return RegExp(r'^\d{10}$').hasMatch(digits) ? null : 'Enter a 10-digit phone number';
}

String? email(String? value) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((value ?? '').trim()) ? null : 'Enter a valid email';

String? phoneOrEmail(String? value) => (value ?? '').contains('@') ? email(value) : phone(value);

String? newPassword(String? value) {
  final length = (value ?? '').length;
  return length < 8 || length > 64 ? 'Use 8 to 64 characters' : null;
}

String? code(String? value) => RegExp(r'^\d{6}$').hasMatch(value ?? '') ? null : 'Enter the 6-digit code';

String? amount(String? value) {
  final text = (value ?? '').trim();
  if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(text)) return 'Enter an amount like 1500 or 1500.50';
  return double.parse(text) > 0 ? null : 'The amount must be more than 0';
}

String? percent(String? value) {
  final number = int.tryParse((value ?? '').trim());
  return number == null || number < 1 || number > 100 ? 'Enter 1 to 100' : null;
}

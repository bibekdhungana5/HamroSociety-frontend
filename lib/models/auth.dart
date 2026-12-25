import 'json.dart';

class AppUser {
  final String id;
  final String fullName;
  final String phone;
  final String? email;
  final String platformRole;

  const AppUser({required this.id, required this.fullName, required this.phone, this.email, required this.platformRole});

  bool get isDeveloper => platformRole == 'DEVELOPER';

  factory AppUser.fromJson(Json json) => AppUser(
        id: json['id'],
        fullName: json['fullName'] ?? '',
        phone: json['phone'] ?? '',
        email: json['email'],
        platformRole: json['platformRole'] ?? 'USER',
      );
}

/// One society the user belongs to, with the role there.
class SocietyOption {
  final String societyId;
  final String societyName;
  final String memberId;
  final String role;
  final String? committeePosition;

  const SocietyOption({
    required this.societyId,
    required this.societyName,
    required this.memberId,
    required this.role,
    this.committeePosition,
  });

  bool get isAdmin => role == 'ADMIN';
  bool get isManager => role == 'ADMIN' || role == 'COMMITTEE';

  factory SocietyOption.fromJson(Json json) => SocietyOption(
        societyId: json['societyId'],
        societyName: json['societyName'] ?? '',
        memberId: json['memberId'],
        role: json['role'],
        committeePosition: json['committeePosition'],
      );
}

class AuthResult {
  final String accessToken;
  final String refreshToken;
  final AppUser user;
  final String? selectedSocietyId;
  final List<SocietyOption> societies;

  const AuthResult({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
    this.selectedSocietyId,
    required this.societies,
  });

  factory AuthResult.fromJson(Json json) => AuthResult(
        accessToken: json['accessToken'],
        refreshToken: json['refreshToken'],
        user: AppUser.fromJson(json['user']),
        selectedSocietyId: json['selectedSocietyId'],
        societies: toList(json['societies'], SocietyOption.fromJson),
      );
}

class CheckResult {
  final bool mustCreatePassword;
  final String? maskedEmail;

  const CheckResult({required this.mustCreatePassword, this.maskedEmail});

  factory CheckResult.fromJson(Json json) =>
      CheckResult(mustCreatePassword: json['nextStep'] == 'CREATE_PASSWORD', maskedEmail: json['maskedEmail']);
}

class CodeSent {
  final String? maskedEmail;
  final int validMinutes;

  const CodeSent({this.maskedEmail, required this.validMinutes});

  factory CodeSent.fromJson(Json json) =>
      CodeSent(maskedEmail: json['maskedEmail'], validMinutes: json['validMinutes'] ?? 10);
}

import 'auth.dart';
import 'json.dart';

/// What the applicant sees about their own request.
class SocietyRequest {
  final String id;
  final String name;
  final String status;
  final String? reviewRemarks;
  final DateTime? requestedAt;

  SocietyRequest.fromJson(Json json)
      : id = json['id'],
        name = json['name'],
        status = json['status'],
        reviewRemarks = json['reviewRemarks'],
        requestedAt = toDate(json['requestedAt']);
}

/// What the developer sees when reviewing.
class SocietyReview {
  final String id;
  final String name;
  final String societyType;
  final String? registrationNo;
  final String province;
  final String district;
  final String municipality;
  final int wardNo;
  final String? address;
  final String? contactPhone;
  final String? contactEmail;
  final DateTime? establishedOn;
  final String status;
  final AppUser? applicant;
  final String? reviewRemarks;
  final DateTime? requestedAt;
  final DateTime? reviewedAt;

  String get place => '$municipality-$wardNo, $district';

  SocietyReview.fromJson(Json json)
      : id = json['id'],
        name = json['name'],
        societyType = json['societyType'],
        registrationNo = json['registrationNo'],
        province = json['province'] ?? '',
        district = json['district'] ?? '',
        municipality = json['municipality'] ?? '',
        wardNo = json['wardNo'] ?? 0,
        address = json['address'],
        contactPhone = json['contactPhone'],
        contactEmail = json['contactEmail'],
        establishedOn = toDate(json['establishedOn']),
        status = json['status'],
        applicant = json['applicant'] == null ? null : AppUser.fromJson(json['applicant']),
        reviewRemarks = json['reviewRemarks'],
        requestedAt = toDate(json['requestedAt']),
        reviewedAt = toDate(json['reviewedAt']);
}

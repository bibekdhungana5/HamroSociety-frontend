import 'json.dart';

const memberRoles = ['RESIDENT', 'COMMITTEE', 'ADMIN'];
const genders = ['MALE', 'FEMALE', 'OTHER'];
const ownershipTypes = ['OWNER', 'TENANT'];

/// Full details. Only admin and committee get this.
class Member {
  final String id;
  final String fullName;
  final String phone;
  final String? email;
  final String? householdId;
  final String? householdNo;
  final String? gender;
  final DateTime? dateOfBirth;
  final String? citizenshipNo;
  final String? relationToHead;
  final String role;
  final String? committeePosition;
  final String registrationStatus;
  final DateTime? joinedOn;

  Member.fromJson(Json json)
      : id = json['id'],
        fullName = json['fullName'],
        phone = json['phone'],
        email = json['email'],
        householdId = json['householdId'],
        householdNo = json['householdNo'],
        gender = json['gender'],
        dateOfBirth = toDate(json['dateOfBirth']),
        citizenshipNo = json['citizenshipNo'],
        relationToHead = json['relationToHead'],
        role = json['role'],
        committeePosition = json['committeePosition'],
        registrationStatus = json['registrationStatus'],
        joinedOn = toDate(json['joinedOn']);
}

/// The only details a resident can see about others.
class MemberSummary {
  final String id;
  final String fullName;
  final String role;
  final String? committeePosition;
  final String? householdNo;

  MemberSummary.fromJson(Json json)
      : id = json['id'],
        fullName = json['fullName'],
        role = json['role'],
        committeePosition = json['committeePosition'],
        householdNo = json['householdNo'];
}

class Household {
  final String id;
  final String householdNo;
  final String? houseNumber;
  final String ownershipType;
  final String status;
  final String? headMemberId;
  final String? headMemberName;

  String get title => headMemberName == null ? 'House $householdNo' : 'House $householdNo - $headMemberName';

  Household.fromJson(Json json)
      : id = json['id'],
        householdNo = json['householdNo'],
        houseNumber = json['houseNumber'],
        ownershipType = json['ownershipType'],
        status = json['status'],
        headMemberId = json['headMemberId'],
        headMemberName = json['headMemberName'];
}

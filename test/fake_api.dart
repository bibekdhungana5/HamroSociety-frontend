import 'dart:convert';

import 'package:hamro_society_app/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_storage.dart';

const _long = 'A very long name that a real society could have in Lalitpur Metropolitan City';
const _user = {'id': 'u1', 'fullName': 'Hari Prasad Shrestha', 'phone': '9841234567', 'email': 'hari@test.com'};

Map<String, dynamic> _page(List<Object> items) =>
    {'items': items, 'page': 0, 'size': 20, 'totalItems': items.length, 'totalPages': 1};

Map<String, dynamic> _auth(String role) => {
      'accessToken': 'a',
      'refreshToken': 'r',
      'user': {..._user, 'platformRole': role == 'DEVELOPER' ? 'DEVELOPER' : 'USER'},
      'selectedSocietyId': role == 'DEVELOPER' ? null : 's1',
      'societies': role == 'DEVELOPER'
          ? []
          : [
              for (final id in ['s1', 's2'])
                {'societyId': id, 'societyName': _long, 'memberId': 'm1', 'role': role, 'committeePosition': null},
            ],
    };

final _member = {
  'id': 'm1', 'fullName': _long, 'phone': '9841234567', 'email': 'someone.with.a.long.address@example.com', //
  'householdId': 'h1', 'householdNo': '42', 'gender': 'MALE', 'dateOfBirth': '1990-01-01', 'citizenshipNo': '12-34',
  'relationToHead': 'Son', 'role': 'COMMITTEE', 'committeePosition': 'Treasurer',
  'registrationStatus': 'PRE_REGISTERED', 'joinedOn': null,
};
final _house = {
  'id': 'h1', 'householdNo': '42', 'houseNumber': '4B', 'ownershipType': 'OWNER', 'status': 'ACTIVE', //
  'headMemberId': 'm1', 'headMemberName': _long,
};
final _invoice = {
  'id': 'i1', 'householdId': 'h1', 'householdNo': '42', 'feeName': _long, 'periodStart': '2026-12-01', //
  'periodEnd': '2026-12-31', 'amountDue': 1234567.5, 'amountPaid': 0, 'amountLeft': 1234567.5,
  'dueDate': '2026-12-15', 'status': 'OVERDUE',
};
final _payment = {
  'id': 'p1', 'receiptNo': 'R-20261225-9F3A61BC', 'invoiceId': 'i1', 'householdId': 'h1', 'householdNo': '42', //
  'feeName': _long, 'amount': 1234567.5, 'method': 'BANK_TRANSFER', 'transactionRef': 'x', 'status': 'COMPLETED',
  'paidAt': '2026-12-20T10:00:00', 'receivedBy': 'Sita Gurung',
};
final _fund = {'id': 'f1', 'name': _long, 'description': 'For repairs', 'balance': 98765432.1, 'active': true};
final _society = {
  'id': 's1', 'name': _long, 'societyType': 'TOL_DEVELOPMENT_ORG', 'registrationNo': 'LMC-TDO-2081-042', //
  'province': 'Bagmati', 'district': 'Lalitpur', 'municipality': 'Lalitpur Metropolitan City', 'wardNo': 16,
  'address': 'Sundhara Chowk', 'contactPhone': null, 'contactEmail': null, 'establishedOn': null,
  'status': 'PENDING', 'applicant': {..._user, 'platformRole': 'USER'}, 'reviewRemarks': null,
  'requestedAt': '2026-12-20T10:00:00', 'reviewedAt': null,
};
final _notice = {
  'id': 'n1', 'title': _long, 'body': '$_long. $_long. $_long.', 'category': 'MAINTENANCE', 'pinned': true, //
  'status': 'DRAFT', 'publishedBy': 'Sita', 'publishedAt': '2026-12-20T10:00:00', 'expiresAt': null,
};
final _proposal = {
  'id': 'v1', 'title': _long, 'description': _long, 'estimatedCost': 96000, 'status': 'VOTING_OPEN', //
  'votingStartsAt': '2020-01-01T10:00:00', 'votingEndsAt': '2090-01-01T10:00:00', 'quorumPercent': 50,
  'approvalPercent': 51, 'proposedBy': 'Sita',
};
final _complaint = {
  'id': 'c1', 'category': 'ELECTRICITY', 'title': _long, 'description': _long, 'priority': 'HIGH', //
  'status': 'IN_PROGRESS', 'submittedBy': 'Hari', 'assignedTo': null, 'resolutionNote': null,
  'createdAt': '2026-12-20T10:00:00', 'resolvedAt': null,
};
final _alert = {
  'id': 'e1', 'alertType': 'FIRE', 'severity': 'CRITICAL', 'title': _long, 'message': _long, 'status': 'ACTIVE', //
  'sentBy': 'Sita', 'sentAt': '2026-12-20T10:00:00',
};

/// Test answers with long texts and big amounts, to find layout problems.
/// Every path the app asks for must be here, so a typo in a path fails the test.
Object? _answer(String path, String role) => switch (path) {
      '/api/auth/refresh' => _auth(role),
      '/api/auth/check' => {'nextStep': 'ENTER_PASSWORD', 'maskedEmail': 'h***@test.com'},
      '/api/auth/send-code' => {'maskedEmail': 'h***@test.com', 'validMinutes': 10},
      '/api/society-registrations/mine' => [
          for (final status in ['PENDING', 'REJECTED', 'ACTIVE'])
            {'id': status, 'name': _long, 'status': status, 'reviewRemarks': _long, 'requestedAt': '2026-12-20T10:00:00'},
        ],
      '/api/developer/societies' => _page([_society]),
      '/api/developer/societies/s1' => _society,
      '/api/members' || '/api/members/directory' => _page([_member]),
      '/api/members/m1' => _member,
      '/api/households' => _page([_house]),
      '/api/households/h1' => _house,
      '/api/fee-types' => [
          {'id': 'ft1', 'name': _long, 'description': '', 'amount': 1500, 'frequency': 'MONTHLY', 'active': true},
        ],
      '/api/invoices' || '/api/invoices/mine' => _page([_invoice]),
      '/api/invoices/i1' => _invoice,
      '/api/payments' || '/api/payments/mine' => _page([_payment]),
      '/api/funds' => [_fund],
      '/api/funds/summary' => {
          'totalBalance': 98765432.1, 'totalIncome': 98765432.1, 'totalExpense': 5000, //
          'categories': [
            {'type': 'EXPENSE', 'category': 'INFRASTRUCTURE', 'total': 98765432.1},
          ],
        },
      '/api/transactions' => _page([
          {
            'id': 't1', 'fundId': 'f1', 'fundName': _long, 'type': 'EXPENSE', 'category': 'SALARY', //
            'amount': 1234567.5, 'date': '2026-12-20', 'description': _long, 'vendorName': 'Ram', 'paymentId': null,
            'approvalStatus': 'PENDING', 'recordedBy': 'Sita', 'approvedBy': null,
          },
        ]),
      '/api/notices' || '/api/notices/all' => _page([_notice]),
      '/api/notices/n1' => _notice,
      '/api/notifications' => _page([
          {
            'id': 'x1', 'type': 'PAYMENT', 'title': _long, 'body': _long, 'refType': 'INVOICE', 'refId': 'i1', //
            'read': false, 'createdAt': '2026-12-20T10:00:00',
          },
        ]),
      '/api/notifications/unread-count' => 120,
      '/api/proposals' => _page([_proposal]),
      '/api/proposals/v1' => {'proposal': _proposal, 'myVote': null, 'counts': null},
      '/api/proposals/v2' => {
          'proposal': {..._proposal, 'status': 'APPROVED'},
          'myVote': 'FOR',
          'counts': {'inFavor': 36, 'against': 9, 'abstain': 5},
        },
      '/api/complaints' || '/api/complaints/mine' => _page([_complaint]),
      '/api/complaints/c1' => _complaint,
      '/api/emergency-alerts' => _page([_alert]),
      '/api/emergency-alerts/active' => [_alert],
      _ => throw StateError('No test answer for $path'),
    };

enum Mode { data, empty, error }

/// [Mode.empty] gives empty lists, and [Mode.error] fails everything except the login.
ApiClient fakeApi({String? role, Mode mode = Mode.data, void Function(String path)? onUnknown}) {
  final storage = FakeStorage()..refreshToken = role == null ? null : 'r';
  return ApiClient(
    storage: storage,
    client: MockClient((request) async {
      final path = request.url.path;
      http.Response json(int status, Object body) =>
          http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});
      if (mode == Mode.error && !path.startsWith('/api/auth/')) {
        return json(500, {'success': false, 'message': 'Something went wrong. Please try again later.'});
      }
      Object? data;
      try {
        data = _answer(path, role ?? 'RESIDENT');
      } on StateError {
        onUnknown?.call(path);
        return json(404, {'success': false, 'message': 'No test answer for $path'});
      }
      if (mode == Mode.empty && !path.startsWith('/api/auth/')) {
        if (data is List) data = [];
        if (data is Map && data.containsKey('items')) data = _page([]);
      }
      return json(200, {'success': true, 'message': 'ok', 'data': data});
    }),
  );
}

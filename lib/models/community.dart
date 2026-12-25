import 'json.dart';

const noticeCategories = ['GENERAL', 'MEETING', 'PAYMENT', 'MAINTENANCE', 'EVENT', 'URGENT'];
const complaintCategories = ['WATER', 'ELECTRICITY', 'SANITATION', 'ROAD', 'SECURITY', 'NOISE', 'OTHER'];
const complaintPriorities = ['LOW', 'MEDIUM', 'HIGH'];
const alertTypes = ['FIRE', 'MEDICAL', 'SECURITY', 'EARTHQUAKE', 'FLOOD', 'OTHER'];
const alertSeverities = ['INFO', 'WARNING', 'CRITICAL'];

class Notice {
  final String id;
  final String title;
  final String body;
  final String category;
  final bool pinned;
  final String status;
  final String? publishedBy;
  final DateTime? publishedAt;
  final DateTime? expiresAt;

  Notice.fromJson(Json json)
      : id = json['id'],
        title = json['title'],
        body = json['body'],
        category = json['category'],
        pinned = json['pinned'],
        status = json['status'],
        publishedBy = json['publishedBy'],
        publishedAt = toDate(json['publishedAt']),
        expiresAt = toDate(json['expiresAt']);
}

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String? body;
  final String? refType;
  final String? refId;
  final bool read;
  final DateTime? createdAt;

  AppNotification.fromJson(Json json)
      : id = json['id'],
        type = json['type'],
        title = json['title'],
        body = json['body'],
        refType = json['refType'],
        refId = json['refId'],
        read = json['read'],
        createdAt = toDate(json['createdAt']);
}

class Proposal {
  final String id;
  final String title;
  final String description;
  final double? estimatedCost;
  final String status;
  final DateTime? votingStartsAt;
  final DateTime? votingEndsAt;
  final int quorumPercent;
  final int approvalPercent;
  final String? proposedBy;

  bool get isDraft => status == 'DRAFT';
  bool get isDecided => status == 'APPROVED' || status == 'REJECTED';
  bool get hasStarted => votingStartsAt == null || !votingStartsAt!.isAfter(DateTime.now());
  bool get hasEnded => votingEndsAt != null && !votingEndsAt!.isAfter(DateTime.now());
  bool get canVote => status == 'VOTING_OPEN' && hasStarted && !hasEnded;

  Proposal.fromJson(Json json)
      : id = json['id'],
        title = json['title'],
        description = json['description'],
        estimatedCost = json['estimatedCost'] == null ? null : toMoney(json['estimatedCost']),
        status = json['status'],
        votingStartsAt = toDate(json['votingStartsAt']),
        votingEndsAt = toDate(json['votingEndsAt']),
        quorumPercent = json['quorumPercent'] ?? 0,
        approvalPercent = json['approvalPercent'] ?? 0,
        proposedBy = json['proposedBy'];
}

class VoteCounts {
  final int inFavor;
  final int against;
  final int abstain;

  int get total => inFavor + against + abstain;

  VoteCounts.fromJson(Json json)
      : inFavor = json['inFavor'],
        against = json['against'],
        abstain = json['abstain'];
}

/// counts is null until the voting is decided.
class ProposalDetail {
  final Proposal proposal;
  final String? myVote;
  final VoteCounts? counts;

  ProposalDetail.fromJson(Json json)
      : proposal = Proposal.fromJson(json['proposal']),
        myVote = json['myVote'],
        counts = json['counts'] == null ? null : VoteCounts.fromJson(json['counts']);
}

class Complaint {
  final String id;
  final String category;
  final String title;
  final String description;
  final String priority;
  final String status;
  final String? submittedBy;
  final String? assignedTo;
  final String? resolutionNote;
  final DateTime? createdAt;
  final DateTime? resolvedAt;

  /// The only changes the backend allows from each status.
  List<String> get nextStatuses => switch (status) {
        'OPEN' => ['IN_PROGRESS', 'REJECTED'],
        'IN_PROGRESS' => ['RESOLVED', 'REJECTED'],
        'RESOLVED' => ['CLOSED'],
        _ => [],
      };

  Complaint.fromJson(Json json)
      : id = json['id'],
        category = json['category'],
        title = json['title'],
        description = json['description'],
        priority = json['priority'],
        status = json['status'],
        submittedBy = json['submittedBy'],
        assignedTo = json['assignedTo'],
        resolutionNote = json['resolutionNote'],
        createdAt = toDate(json['createdAt']),
        resolvedAt = toDate(json['resolvedAt']);
}

class EmergencyAlert {
  final String id;
  final String alertType;
  final String severity;
  final String title;
  final String message;
  final String status;
  final String? sentBy;
  final DateTime? sentAt;

  bool get isActive => status == 'ACTIVE';

  EmergencyAlert.fromJson(Json json)
      : id = json['id'],
        alertType = json['alertType'],
        severity = json['severity'],
        title = json['title'],
        message = json['message'],
        status = json['status'],
        sentBy = json['sentBy'],
        sentAt = toDate(json['sentAt']);
}

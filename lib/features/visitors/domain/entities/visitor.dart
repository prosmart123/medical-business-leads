import 'dart:typed_data';

class Visitor {
  const Visitor({
    required this.id,
    required this.name,
    required this.organization,
    required this.designation,
    required this.mobile,
    required this.email,
    required this.countryCode,
    required this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.priority = LeadPriority.normal,
    this.followUp = FollowUpStatus.none,
    required this.card,
    this.backCard,
  });

  final String id;
  final String name;
  final String organization;
  final String designation;
  final String mobile;
  final String email;
  final String countryCode;
  final DateTime createdAt;
  // Preserve PostgreSQL's exact timestamp precision for optimistic locking.
  final String? updatedAt;
  final String? createdBy;
  final LeadPriority priority;
  final FollowUpStatus followUp;
  final VisitingCard? card;
  final VisitingCard? backCard;
}

enum LeadPriority {
  low('Low'),
  normal('Normal'),
  high('High');

  const LeadPriority(this.label);
  final String label;
}

enum FollowUpStatus {
  none('No follow-up'),
  pending('Pending'),
  completed('Completed');

  const FollowUpStatus(this.label);
  final String label;
}

class VisitingCard {
  const VisitingCard.asset(String path) : this._(assetPath: path);

  const VisitingCard.stored(String path) : this._(storagePath: path);

  const VisitingCard.upload(Uint8List data, String type, String id)
    : this._(bytes: data, mimeType: type, uploadId: id);

  const VisitingCard._({
    this.assetPath,
    this.storagePath,
    this.bytes,
    this.mimeType,
    this.uploadId,
  });

  final String? assetPath;
  final String? storagePath;
  final Uint8List? bytes;
  final String? mimeType;
  final String? uploadId;
}

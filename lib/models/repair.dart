/// Typed representations of the Module B API. Status keys remain wire values
/// so a newer server status can still be shown and passed through safely.
enum RepairStatus {
  pending('pending'),
  accepted('accepted'),
  inProgress('in_progress'),
  completed('completed'),
  rejected('rejected'),
  cancelled('cancelled'),
  unableToRepair('unable_to_repair'),
  unknown('');

  const RepairStatus(this.key);
  final String key;

  static RepairStatus parse(String key) =>
      values.firstWhere((value) => value.key == key, orElse: () => unknown);

  bool get active => this == pending || this == accepted || this == inProgress;
  bool get terminal => !active && this != unknown;
  bool get needsReason => this == rejected || this == unableToRepair;
}

enum RepairAction { edit, cancel, transition }

typedef RepairJson = Map<String, Object?>;

class RepairRequest {
  const RepairRequest({
    required this.id,
    required this.category,
    required this.itemName,
    required this.partnerName,
    required this.statusKey,
    this.partnerId,
    this.description,
    this.createdAt,
    this.updatedAt,
  });

  factory RepairRequest.fromJson(RepairJson json) => RepairRequest(
    id: _id(json['id']),
    category: _requiredText(json['category']),
    itemName: _requiredText(json['item_name']),
    partnerName: _requiredText(json['mitra_name']),
    statusKey: _requiredText(json['status']),
    partnerId: json['mitra_id'] == null ? null : _id(json['mitra_id']),
    description: _optionalText(json['description']),
    createdAt: _date(json['created_at']),
    updatedAt: _date(json['updated_at']),
  );

  final int id;
  final String category, itemName, partnerName, statusKey;
  final int? partnerId;
  final String? description;
  final DateTime? createdAt, updatedAt;

  RepairStatus get status => RepairStatus.parse(statusKey);
}

enum RepairScope { all, pending, active, history }

class RepairPage {
  const RepairPage({
    required this.items,
    this.nextBefore,
    this.preview,
    this.counts,
    this.hasPagination = false,
  });

  factory RepairPage.fromJson(RepairJson json) {
    final items = json['results'];
    if (items is! List<Object?>) {
      throw const FormatException('Expected repair results');
    }
    final preview = json['preview'];
    final rawCounts = json['counts'];
    final counts = rawCounts == null ? null : _object(rawCounts);
    final nextBefore = json['next_before'];
    return RepairPage(
      items: items
          .map((item) => RepairRequest.fromJson(_object(item)))
          .toList(),
      nextBefore: nextBefore == null ? null : _id(nextBefore),
      preview: preview == null
          ? null
          : _array(preview)
                .map((item) => RepairRequest.fromJson(_object(item)))
                .toList(),
      counts: counts == null
          ? null
          : (
              pending: _count(counts['pending']),
              active: _count(counts['active']),
              history: _count(counts['history']),
            ),
      hasPagination: json.containsKey('next_before'),
    );
  }

  final List<RepairRequest> items;
  final int? nextBefore;
  final List<RepairRequest>? preview;
  final ({int pending, int active, int history})? counts;
  final bool hasPagination;
}

class RepairHistoryEntry {
  const RepairHistoryEntry({
    required this.statusKey,
    this.fromStatus,
    this.occurredAt,
    this.actorRole,
    this.reason,
  });

  factory RepairHistoryEntry.fromJson(RepairJson json) => RepairHistoryEntry(
    statusKey: _requiredText(json['to_status']),
    fromStatus: _optionalText(json['from_status']),
    occurredAt: _date(json['occurred_at']),
    actorRole: _optionalText(json['actor_role']),
    reason: _optionalText(json['reason']),
  );

  final String statusKey;
  final String? fromStatus, actorRole, reason;
  final DateTime? occurredAt;
}

class RepairDetail {
  const RepairDetail({
    required this.request,
    this.actions = const {},
    this.transitions = const [],
    this.history = const [],
  });

  factory RepairDetail.fromJson(RepairJson json) {
    final actions = _array(json['allowed_actions']).map(_requiredText).toSet();
    return RepairDetail(
      request: RepairRequest.fromJson(json),
      actions: {
        for (final action in RepairAction.values)
          if (actions.contains(action.name)) action,
      },
      transitions: _array(json['allowed_transitions'])
          .map((value) => RepairStatus.parse(_requiredText(value)))
          .where((status) => status != RepairStatus.unknown)
          .toList(),
      history: _array(json['status_history'])
          .map((value) => RepairHistoryEntry.fromJson(_object(value)))
          .toList(),
    );
  }

  final RepairRequest request;
  final Set<RepairAction> actions;
  final List<RepairStatus> transitions;
  final List<RepairHistoryEntry> history;
}

/// Only construct this from the registered partner detail API, never from a map result.
class RegisteredRepairPartner {
  const RegisteredRepairPartner({
    required this.id,
    required this.name,
    required this.services,
  });

  factory RegisteredRepairPartner.fromDetail(RepairJson json, int expectedId) {
    final id = _id(json['id']);
    if (id != expectedId) throw const FormatException('Partner ID mismatch');
    return RegisteredRepairPartner(
      id: id,
      name: _requiredText(json['name']),
      services: _array(json['layanan']).whereType<String>().toList(),
    );
  }

  final int id;
  final String name;
  final List<String> services;
}

RepairJson _object(Object? value) {
  if (value is RepairJson) return value;
  throw const FormatException('Expected an object');
}

List<Object?> _array(Object? value) {
  if (value == null) return const [];
  if (value is List<Object?>) return value;
  throw const FormatException('Expected a list');
}

int _id(Object? value) {
  if (value is int && value > 0) return value;
  throw const FormatException('Invalid record ID');
}

int _count(Object? value) {
  if (value is int && value >= 0) return value;
  throw const FormatException('Invalid repair count');
}

String _requiredText(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value;
  throw const FormatException('Missing or invalid repair text');
}

String? _optionalText(Object? value) {
  if (value == null || value is String) return value as String?;
  throw const FormatException('Invalid optional repair text');
}

DateTime? _date(Object? value) {
  if (value == null) return null;
  if (value is String) {
    final date = DateTime.tryParse(value);
    if (date != null) return date;
  }
  throw const FormatException('Invalid repair timestamp');
}

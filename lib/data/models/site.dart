import 'package:equatable/equatable.dart';

import '../../core/utils/copy.dart';
import '../../core/utils/js_compat.dart';

/// Site statuses (web `SITE_STATUS`).
class SiteStatus {
  SiteStatus._();
  static const String active = 'active';
  static const String onhold = 'onhold';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';
  static const List<String> all = [active, onhold, completed, cancelled];
  static const Map<String, String> labelEn = {
    active: 'Active',
    onhold: 'On hold',
    completed: 'Completed',
    cancelled: 'Cancelled',
  };
}

class Site extends Equatable {
  const Site({
    required this.id,
    required this.name,
    this.type = 'normal',
    this.contractAmount,
    this.createdAt = '',
    this.status = SiteStatus.active,
    this.statusDate = '',
    this.statusReason = '',
    this.clientName = '',
    this.clientPhone = '',
    this.location = '',
    this.materialIncluded,
  });

  final String id;
  final String name;

  /// `contract` | `normal`
  final String type;
  final double? contractAmount;
  final String createdAt;

  /// `active` | `onhold` | `completed` | `cancelled`
  final String status;
  final String statusDate;
  final String statusReason;
  final String clientName;
  final String clientPhone;
  final String location;

  /// Does the contract price include materials? null => contract sites: true,
  /// normal sites: false (web `matIncluded`).
  final bool? materialIncluded;

  bool get isContract => type == 'contract';

  /// web `siteStatus(s)`: unknown status => active.
  String get effectiveStatus => SiteStatus.all.contains(status) ? status : SiteStatus.active;

  /// web `isOpenSite`: only active sites are offered for new attendance.
  bool get isOpen => effectiveStatus == SiteStatus.active;

  /// web `matIncluded(site)`
  bool get matIncluded => materialIncluded ?? isContract;

  Site copyWith({
    String? name,
    String? type,
    Object? contractAmount = keep,
    String? createdAt,
    String? status,
    String? statusDate,
    String? statusReason,
    String? clientName,
    String? clientPhone,
    String? location,
    Object? materialIncluded = keep,
  }) =>
      Site(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        contractAmount: contractAmount == keep ? this.contractAmount : contractAmount as double?,
        createdAt: createdAt ?? this.createdAt,
        status: status ?? this.status,
        statusDate: statusDate ?? this.statusDate,
        statusReason: statusReason ?? this.statusReason,
        clientName: clientName ?? this.clientName,
        clientPhone: clientPhone ?? this.clientPhone,
        location: location ?? this.location,
        materialIncluded: materialIncluded == keep ? this.materialIncluded : materialIncluded as bool?,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'contractAmount': jnn(contractAmount),
        'createdAt': createdAt,
        'status': status,
        'statusDate': statusDate,
        'statusReason': statusReason,
        'clientName': clientName,
        'clientPhone': clientPhone,
        'location': location,
        if (materialIncluded != null) 'materialIncluded': materialIncluded,
      };

  /// Trusting parse of already-sanitised JSON. Use `sanitizeState` for
  /// untrusted input.
  factory Site.fromJson(Map<String, dynamic> j) => Site(
        id: j['id'] as String,
        name: j['name'] as String,
        type: (j['type'] as String?) ?? 'normal',
        contractAmount: (j['contractAmount'] as num?)?.toDouble(),
        createdAt: (j['createdAt'] as String?) ?? '',
        status: (j['status'] as String?) ?? SiteStatus.active,
        statusDate: (j['statusDate'] as String?) ?? '',
        statusReason: (j['statusReason'] as String?) ?? '',
        clientName: (j['clientName'] as String?) ?? '',
        clientPhone: (j['clientPhone'] as String?) ?? '',
        location: (j['location'] as String?) ?? '',
        materialIncluded: j['materialIncluded'] as bool?,
      );

  @override
  List<Object?> get props => [
        id, name, type, contractAmount, createdAt, status, statusDate, statusReason,
        clientName, clientPhone, location, materialIncluded,
      ];
}

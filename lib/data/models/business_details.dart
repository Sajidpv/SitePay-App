import 'dart:convert';

import 'package:equatable/equatable.dart';

/// Optional "Business details" shown in the letterhead of every document.
/// Stored as one small JSON string (`sitepay_business`) in the key/value store.
class BusinessDetails extends Equatable {
  const BusinessDetails({this.name = '', this.phone = '', this.address = '', this.registration = ''});

  /// Letterhead name; when empty the documents show `SitePay`.
  final String name;
  final String phone;
  final String address;

  /// GSTIN / registration text (free text).
  final String registration;

  static const BusinessDetails empty = BusinessDetails();

  /// The name printed in the letterhead (`SitePay` by default).
  String get displayName => name.trim().isEmpty ? 'SitePay' : name.trim();

  /// `true` when the user filled in any detail: the letterhead is shown.
  bool get hasAny => name.trim().isNotEmpty || phone.trim().isNotEmpty || address.trim().isNotEmpty || registration.trim().isNotEmpty;

  BusinessDetails copyWith({String? name, String? phone, String? address, String? registration}) =>
      BusinessDetails(name: name ?? this.name, phone: phone ?? this.phone, address: address ?? this.address, registration: registration ?? this.registration);

  static String _s(Object? v, int max) {
    final s = v is String ? v.trim() : '';
    return s.length > max ? s.substring(0, max) : s;
  }

  Map<String, Object?> toJson() => {'name': name, 'phone': phone, 'address': address, 'registration': registration};

  factory BusinessDetails.fromJson(Map<dynamic, dynamic> j) =>
      BusinessDetails(name: _s(j['name'], 80), phone: _s(j['phone'], 30), address: _s(j['address'], 200), registration: _s(j['registration'], 80));

  String encode() => hasAny ? jsonEncode(toJson()) : '';

  static BusinessDetails decode(String? raw) {
    if (raw == null || raw.isEmpty) return empty;
    try {
      final o = jsonDecode(raw);
      if (o is Map) return BusinessDetails.fromJson(o);
    } catch (_) {/* fall through */}
    return empty;
  }

  @override
  List<Object?> get props => [name, phone, address, registration];
}

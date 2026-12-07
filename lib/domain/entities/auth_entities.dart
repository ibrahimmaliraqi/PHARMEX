import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.preferredLocale,
    this.phone,
    this.defaultPharmacyId,
  });

  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String preferredLocale;
  final String? defaultPharmacyId;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'].toString(),
      fullName: (json['full_name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: json['phone']?.toString(),
      preferredLocale: (json['preferred_locale'] ?? 'ar').toString(),
      defaultPharmacyId: json['default_pharmacy_id']?.toString(),
    );
  }

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? preferredLocale,
    String? defaultPharmacyId,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      preferredLocale: preferredLocale ?? this.preferredLocale,
      defaultPharmacyId: defaultPharmacyId ?? this.defaultPharmacyId,
    );
  }

  @override
  List<Object?> get props => [
        id,
        fullName,
        email,
        phone,
        preferredLocale,
        defaultPharmacyId,
      ];
}

class Pharmacy extends Equatable {
  const Pharmacy({
    required this.id,
    required this.ownerUserId,
    required this.name,
    required this.currencyCode,
    required this.nearExpiryDays,
    this.licenseNumber,
    this.phone,
    this.address,
    this.city,
    this.logoUrl,
    this.createdAt,
  });

  final String id;
  final String ownerUserId;
  final String name;
  final String? licenseNumber;
  final String? phone;
  final String? address;
  final String? city;
  final String? logoUrl;
  final String currencyCode;
  final int nearExpiryDays;
  final DateTime? createdAt;

  factory Pharmacy.fromJson(Map<String, dynamic> json) {
    return Pharmacy(
      id: json['id'].toString(),
      ownerUserId: json['owner_user_id'].toString(),
      name: (json['name'] ?? '').toString(),
      licenseNumber: json['license_number']?.toString(),
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      logoUrl: json['logo_url']?.toString(),
      currencyCode: (json['currency_code'] ?? 'IQD').toString(),
      nearExpiryDays: (json['near_expiry_days'] as num?)?.toInt() ?? 90,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        ownerUserId,
        name,
        licenseNumber,
        phone,
        address,
        city,
        logoUrl,
        currencyCode,
        nearExpiryDays,
        createdAt,
      ];
}

class BoundDeviceInfo extends Equatable {
  const BoundDeviceInfo({
    required this.id,
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    required this.status,
    this.osVersion,
    this.appVersion,
    this.lastVerifiedAt,
    this.createdAt,
  });

  final String id;
  final String deviceId;
  final String deviceName;
  final String platform;
  final String? osVersion;
  final String? appVersion;
  final String status;
  final DateTime? lastVerifiedAt;
  final DateTime? createdAt;

  factory BoundDeviceInfo.fromJson(Map<String, dynamic> json) {
    return BoundDeviceInfo(
      id: (json['id'] ?? '').toString(),
      deviceId: (json['device_id'] ?? '').toString(),
      deviceName: (json['device_name'] ?? 'Device').toString(),
      platform: (json['platform'] ?? 'unknown').toString(),
      osVersion: json['os_version']?.toString(),
      appVersion: json['app_version']?.toString(),
      status: (json['status'] ?? 'active').toString(),
      lastVerifiedAt: json['last_verified_at'] != null
          ? DateTime.tryParse(json['last_verified_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        deviceId,
        deviceName,
        platform,
        osVersion,
        appVersion,
        status,
        lastVerifiedAt,
        createdAt,
      ];
}

import 'package:pharmex/domain/entities/auth_entities.dart';

abstract class PharmacyRepository {
  Future<Pharmacy> setupPharmacy({
    required String name,
    String? licenseNumber,
    String? phone,
    String? address,
    String? city,
    int nearExpiryDays = 90,
  });

  Future<Pharmacy> updatePharmacy({
    required String pharmacyId,
    required String name,
    String? licenseNumber,
    String? phone,
    String? address,
    String? city,
    int? nearExpiryDays,
  });

  Future<Pharmacy?> getPharmacy(String pharmacyId);
}

import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/domain/entities/auth_entities.dart';
import 'package:pharmex/domain/repositories/pharmacy_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PharmacyRepositoryImpl implements PharmacyRepository {
  PharmacyRepositoryImpl(this._client);

  final SupabaseClient _client;

  @override
  Future<Pharmacy> setupPharmacy({
    required String name,
    String? licenseNumber,
    String? phone,
    String? address,
    String? city,
    int nearExpiryDays = 90,
  }) async {
    try {
      final res = await _client.rpc(
        'setup_pharmacy',
        params: {
          'p_name': name.trim(),
          'p_license_number': licenseNumber?.trim(),
          'p_phone': phone?.trim(),
          'p_address': address?.trim(),
          'p_city': city?.trim(),
          'p_near_expiry_days': nearExpiryDays,
        },
      );
      return Pharmacy.fromJson(Map<String, dynamic>.from(res as Map));
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<Pharmacy> updatePharmacy({
    required String pharmacyId,
    required String name,
    String? licenseNumber,
    String? phone,
    String? address,
    String? city,
    int? nearExpiryDays,
  }) async {
    try {
      final row = await _client
          .from('pharmacies')
          .update({
            'name': name.trim(),
            'license_number': licenseNumber?.trim().isEmpty == true
                ? null
                : licenseNumber?.trim(),
            'phone': phone?.trim().isEmpty == true ? null : phone?.trim(),
            'address':
                address?.trim().isEmpty == true ? null : address?.trim(),
            'city': city?.trim().isEmpty == true ? null : city?.trim(),
            'near_expiry_days': ?nearExpiryDays,
          })
          .eq('id', pharmacyId)
          .select()
          .single();

      return Pharmacy.fromJson(row);
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<Pharmacy?> getPharmacy(String pharmacyId) async {
    try {
      final row = await _client
          .from('pharmacies')
          .select()
          .eq('id', pharmacyId)
          .maybeSingle();
      return row != null ? Pharmacy.fromJson(row) : null;
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }
}

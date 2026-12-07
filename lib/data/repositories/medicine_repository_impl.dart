import 'dart:typed_data';

import 'package:pharmex/core/config/app_config.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/domain/repositories/medicine_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class MedicineRepositoryImpl implements MedicineRepository {
  MedicineRepositoryImpl(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Medicine>> listMedicines({
    required String pharmacyId,
    String? query,
  }) async {
    try {
      var builder = _client
          .from('medicines')
          .select('*, medicine_batches(quantity, expiry_date)')
          .eq('pharmacy_id', pharmacyId)
          .eq('is_active', true);

      final cleanQuery = query?.replaceAll(RegExp(r'[,()]'), ' ').trim();
      if (cleanQuery != null && cleanQuery.isNotEmpty) {
        builder = builder.or(
          'name.ilike.%$cleanQuery%,'
          'active_ingredient.ilike.%$cleanQuery%,'
          'company_name.ilike.%$cleanQuery%,'
          'barcode.ilike.%$cleanQuery%',
        );
      }

      final rows = await builder.order('name', ascending: true);
      final list = List<Map<String, dynamic>>.from(rows);
      return await Future.wait(list.map(_mapMedicineWithBatches));
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<Medicine?> getMedicineById({
    required String pharmacyId,
    required String medicineId,
  }) async {
    try {
      final row = await _client
          .from('medicines')
          .select('*, medicine_batches(quantity, expiry_date)')
          .eq('pharmacy_id', pharmacyId)
          .eq('id', medicineId)
          .maybeSingle();

      if (row == null) return null;
      return await _mapMedicineWithBatches(row);
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<Medicine?> findByBarcode({
    required String pharmacyId,
    required String barcode,
  }) async {
    try {
      final clean = barcode.trim();
      if (clean.isEmpty) return null;
      final row = await _client
          .from('medicines')
          .select('*, medicine_batches(quantity, expiry_date)')
          .eq('pharmacy_id', pharmacyId)
          .eq('is_active', true)
          .eq('barcode', clean)
          .maybeSingle();

      if (row == null) return null;
      return await _mapMedicineWithBatches(row);
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<Medicine> createMedicine({
    required String pharmacyId,
    required String name,
    required String activeIngredient,
    required String companyName,
    required String dosage,
    required String dosageForm,
    required double purchasePrice,
    required double salePrice,
    String? barcode,
    int lowStockThreshold = 10,
    String? notes,
    Uint8List? imageBytes,
    String? imageExtension,
  }) async {
    try {
      String? imagePath;
      if (imageBytes != null && imageBytes.isNotEmpty) {
        imagePath = await _uploadMedicineImage(
          pharmacyId: pharmacyId,
          bytes: imageBytes,
          extension: imageExtension ?? 'jpg',
        );
      }

      final inserted = await _client
          .from('medicines')
          .insert({
            'pharmacy_id': pharmacyId,
            'barcode':
                barcode?.trim().isEmpty == true ? null : barcode?.trim(),
            'name': name.trim(),
            'active_ingredient': activeIngredient.trim(),
            'company_name': companyName.trim(),
            'dosage': dosage.trim(),
            'dosage_form': dosageForm,
            'purchase_price': purchasePrice,
            'sale_price': salePrice,
            'image_url': imagePath,
            'low_stock_threshold': lowStockThreshold,
            'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
          })
          .select()
          .single();

      return await _mapMedicineWithBatches(inserted);
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<Medicine> updateMedicine({
    required String pharmacyId,
    required String medicineId,
    required String name,
    required String activeIngredient,
    required String companyName,
    required String dosage,
    required String dosageForm,
    required double purchasePrice,
    required double salePrice,
    String? barcode,
    int lowStockThreshold = 10,
    String? notes,
    String? existingImageUrl,
    bool removeImage = false,
    Uint8List? newImageBytes,
    String? newImageExtension,
  }) async {
    try {
      String? imagePath = removeImage ? null : existingImageUrl;
      if (newImageBytes != null && newImageBytes.isNotEmpty) {
        imagePath = await _uploadMedicineImage(
          pharmacyId: pharmacyId,
          bytes: newImageBytes,
          extension: newImageExtension ?? 'jpg',
        );
      }

      final updated = await _client
          .from('medicines')
          .update({
            'barcode':
                barcode?.trim().isEmpty == true ? null : barcode?.trim(),
            'name': name.trim(),
            'active_ingredient': activeIngredient.trim(),
            'company_name': companyName.trim(),
            'dosage': dosage.trim(),
            'dosage_form': dosageForm,
            'purchase_price': purchasePrice,
            'sale_price': salePrice,
            'image_url': imagePath,
            'low_stock_threshold': lowStockThreshold,
            'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
          })
          .eq('pharmacy_id', pharmacyId)
          .eq('id', medicineId)
          .select('*, medicine_batches(quantity, expiry_date)')
          .single();

      return await _mapMedicineWithBatches(updated);
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<({bool deleted, bool archived})> deleteMedicine({
    required String pharmacyId,
    required String medicineId,
  }) async {
    try {
      final res = await _client.rpc(
        'delete_medicine_safe',
        params: {
          'p_pharmacy_id': pharmacyId,
          'p_medicine_id': medicineId,
        },
      );
      final map = Map<String, dynamic>.from(res as Map);
      return (
        deleted: map['deleted'] == true,
        archived: map['archived'] == true,
      );
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<List<MedicineBatch>> listBatches({
    required String pharmacyId,
    required String medicineId,
  }) async {
    try {
      final rows = await _client
          .from('medicine_batches')
          .select()
          .eq('pharmacy_id', pharmacyId)
          .eq('medicine_id', medicineId)
          .order('expiry_date', ascending: true)
          .order('created_at', ascending: true);

      return List<Map<String, dynamic>>.from(rows)
          .map(MedicineBatch.fromJson)
          .toList();
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<MedicineBatch> receiveBatch({
    required String pharmacyId,
    required String medicineId,
    required String batchNumber,
    required int quantity,
    required double purchasePrice,
    required double salePrice,
    required DateTime expiryDate,
    String? notes,
  }) async {
    try {
      final dateStr =
          '${expiryDate.year.toString().padLeft(4, '0')}-${expiryDate.month.toString().padLeft(2, '0')}-${expiryDate.day.toString().padLeft(2, '0')}';

      final res = await _client.rpc(
        'receive_medicine_batch',
        params: {
          'p_pharmacy_id': pharmacyId,
          'p_medicine_id': medicineId,
          'p_batch_number': batchNumber.trim(),
          'p_quantity': quantity,
          'p_purchase_price': purchasePrice,
          'p_sale_price': salePrice,
          'p_expiry_date': dateStr,
          'p_notes': notes?.trim(),
        },
      );
      final map = Map<String, dynamic>.from(res as Map);
      return MedicineBatch.fromJson(
        Map<String, dynamic>.from(map['batch'] as Map),
      );
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  Future<Medicine> _mapMedicineWithBatches(Map<String, dynamic> row) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final rawBatches = row['medicine_batches'];

    int availableStock = 0;
    DateTime? nearestExpiry;

    if (rawBatches is List) {
      for (final b in rawBatches.whereType<Map<String, dynamic>>()) {
        final qty = (b['quantity'] as num?)?.toInt() ?? 0;
        final exp = DateTime.tryParse(b['expiry_date']?.toString() ?? '');
        if (exp != null && qty > 0) {
          final expDay = DateTime(exp.year, exp.month, exp.day);
          if (!expDay.isBefore(today)) {
            availableStock += qty;
            if (nearestExpiry == null || expDay.isBefore(nearestExpiry)) {
              nearestExpiry = expDay;
            }
          }
        }
      }
    }

    final rawImage = row['image_url']?.toString();
    String? signedUrl;
    if (rawImage != null && rawImage.isNotEmpty) {
      if (rawImage.startsWith('http://') || rawImage.startsWith('https://')) {
        signedUrl = rawImage;
      } else {
        try {
          signedUrl = await _client.storage
              .from(AppConfig.storageMedicineBucket)
              .createSignedUrl(rawImage, 3600);
        } catch (_) {
          signedUrl = null;
        }
      }
    }

    return Medicine.fromJson(
      row,
      availableStock: availableStock,
      nearestExpiryDate: nearestExpiry,
      signedImageUrl: signedUrl,
    );
  }

  Future<String> _uploadMedicineImage({
    required String pharmacyId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final safeExt = extension.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final ext = (safeExt == 'png' || safeExt == 'webp') ? safeExt : 'jpg';
    final path = '$pharmacyId/medicines/${const Uuid().v4()}.$ext';
    final contentType = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    await _client.storage.from(AppConfig.storageMedicineBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return path;
  }
}

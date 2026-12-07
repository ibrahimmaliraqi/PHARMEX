import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/utils/validators.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/core/widgets/app_page_header.dart';
import 'package:pharmex/core/widgets/app_text_field.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_state.dart';

class MedicineFormPage extends StatefulWidget {
  const MedicineFormPage({super.key, this.medicineId});

  final String? medicineId;

  bool get isEdit => medicineId != null;

  @override
  State<MedicineFormPage> createState() => _MedicineFormPageState();
}

class _MedicineFormPageState extends State<MedicineFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _barcodeController = TextEditingController();
  final _nameController = TextEditingController();
  final _ingredientController = TextEditingController();
  final _companyController = TextEditingController();
  final _dosageController = TextEditingController();
  final _purchasePriceController = TextEditingController();
  final _salePriceController = TextEditingController();
  final _thresholdController = TextEditingController(text: '10');
  final _notesController = TextEditingController();

  String _dosageForm = 'tablet';
  Uint8List? _pickedImageBytes;
  String? _pickedImageExt;
  String? _existingImageUrl;
  String? _existingSignedUrl;
  bool _removeImage = false;
  bool _hydrated = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) {
      final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
      if (pharmacyId != null) {
        context.read<MedicinesCubit>().loadMedicineDetails(
              pharmacyId: pharmacyId,
              medicineId: widget.medicineId!,
            );
      }
    }
  }

  void _hydrateFromMedicine(Medicine med) {
    if (_hydrated) return;
    _hydrated = true;
    _barcodeController.text = med.barcode ?? '';
    _nameController.text = med.name;
    _ingredientController.text = med.activeIngredient;
    _companyController.text = med.companyName;
    _dosageController.text = med.dosage;
    _purchasePriceController.text = med.purchasePrice.toStringAsFixed(0);
    _salePriceController.text = med.salePrice.toStringAsFixed(0);
    _thresholdController.text = med.lowStockThreshold.toString();
    _notesController.text = med.notes ?? '';
    _dosageForm = med.dosageForm;
    _existingImageUrl = med.imageUrl;
    _existingSignedUrl = med.signedImageUrl;
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _nameController.dispose();
    _ingredientController.dispose();
    _companyController.dispose();
    _dosageController.dispose();
    _purchasePriceController.dispose();
    _salePriceController.dispose();
    _thresholdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 82,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final ext = file.name.split('.').last;
    setState(() {
      _pickedImageBytes = bytes;
      _pickedImageExt = ext;
      _removeImage = false;
    });
  }

  Future<void> _scanBarcode() async {
    final code = await context.push<String>(AppRoutes.scanner);
    if (code != null && code.isNotEmpty && mounted) {
      setState(() => _barcodeController.text = code);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final pharmacyId = context.read<AuthCubit>().state.pharmacy?.id;
    if (pharmacyId == null) return;

    final cubit = context.read<MedicinesCubit>();
    final purchasePrice =
        double.tryParse(_purchasePriceController.text.trim()) ?? 0;
    final salePrice = double.tryParse(_salePriceController.text.trim()) ?? 0;
    final threshold = int.tryParse(_thresholdController.text.trim()) ?? 10;

    final result = widget.isEdit
        ? await cubit.updateMedicine(
            pharmacyId: pharmacyId,
            medicineId: widget.medicineId!,
            name: _nameController.text,
            activeIngredient: _ingredientController.text,
            companyName: _companyController.text,
            dosage: _dosageController.text,
            dosageForm: _dosageForm,
            purchasePrice: purchasePrice,
            salePrice: salePrice,
            barcode: _barcodeController.text,
            lowStockThreshold: threshold,
            notes: _notesController.text,
            existingImageUrl: _existingImageUrl,
            removeImage: _removeImage,
            newImageBytes: _pickedImageBytes,
            newImageExtension: _pickedImageExt,
          )
        : await cubit.createMedicine(
            pharmacyId: pharmacyId,
            name: _nameController.text,
            activeIngredient: _ingredientController.text,
            companyName: _companyController.text,
            dosage: _dosageController.text,
            dosageForm: _dosageForm,
            purchasePrice: purchasePrice,
            salePrice: salePrice,
            barcode: _barcodeController.text,
            lowStockThreshold: threshold,
            notes: _notesController.text,
            imageBytes: _pickedImageBytes,
            imageExtension: _pickedImageExt,
          );

    if (result != null && mounted) {
      final l10n = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEdit ? l10n.medicineUpdated : l10n.medicineCreated,
          ),
        ),
      );
      if (context.canPop()) {
        context.pop(result);
      } else {
        context.go(AppRoutes.medicines);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<MedicinesCubit, MedicinesState>(
      listener: (context, state) {
        if (state.error != null && !state.isSubmitting) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(ErrorMapper.localizedMessage(l10n, state.error!)),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      },
      builder: (context, state) {
        if (widget.isEdit &&
            state.selectedMedicine != null &&
            state.selectedMedicine!.id == widget.medicineId) {
          _hydrateFromMedicine(state.selectedMedicine!);
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.isEdit ? l10n.editMedicineTitle : l10n.addMedicineTitle,
            ),
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: MediaQuery.sizeOf(context).width >= 720
                  ? AppSpacing.pagePaddingDesktop
                  : AppSpacing.pagePaddingMobile,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: AppCard(
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppPageHeader(
                          title: widget.isEdit
                              ? l10n.editMedicineTitle
                              : l10n.addMedicineTitle,
                        ),
                        _ImagePickerRow(
                          pickedBytes: _pickedImageBytes,
                          existingSignedUrl:
                              _removeImage ? null : _existingSignedUrl,
                          onPick: _pickImage,
                          onRemove: () => setState(() {
                            _pickedImageBytes = null;
                            _removeImage = true;
                          }),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: AppTextField(
                                label:
                                    '${l10n.barcodeLabel} (${l10n.optional})',
                                controller: _barcodeController,
                                prefixIcon: Icons.qr_code_2_rounded,
                              ),
                            ),
                            const SizedBox(width: 10),
                            AppButton(
                              label: l10n.scanBarcode,
                              variant: AppButtonVariant.secondary,
                              icon: Icons.qr_code_scanner_rounded,
                              onPressed: _scanBarcode,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: l10n.medicineNameLabel,
                          controller: _nameController,
                          prefixIcon: Icons.medication_outlined,
                          validator: (v) =>
                              AppValidators.requiredField(v, l10n),
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: l10n.activeIngredientLabel,
                          controller: _ingredientController,
                          prefixIcon: Icons.science_outlined,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: l10n.companyNameLabel,
                          controller: _companyController,
                          prefixIcon: Icons.factory_outlined,
                        ),
                        const SizedBox(height: 14),
                        LayoutBuilder(
                          builder: (context, c) {
                            final wide = c.maxWidth >= 520;
                            final dosageField = AppTextField(
                              label: l10n.dosageLabel,
                              hintText: l10n.dosageHint,
                              controller: _dosageController,
                            );
                            final formField = Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.dosageFormLabel,
                                  style: Theme.of(context).textTheme.labelMedium,
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  initialValue: _dosageForm,
                                  items: AppConstants.dosageForms
                                      .map(
                                        (code) => DropdownMenuItem(
                                          value: code,
                                          child: Text(
                                            l10n.dosageFormName(code),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _dosageForm = v);
                                    }
                                  },
                                ),
                              ],
                            );

                            if (wide) {
                              return Row(
                                children: [
                                  Expanded(child: dosageField),
                                  const SizedBox(width: 14),
                                  Expanded(child: formField),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                dosageField,
                                const SizedBox(height: 14),
                                formField,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        LayoutBuilder(
                          builder: (context, c) {
                            final wide = c.maxWidth >= 520;
                            final purchaseField = AppTextField(
                              label: l10n.purchasePriceLabel,
                              controller: _purchasePriceController,
                              keyboardType: TextInputType.number,
                              validator: (v) =>
                                  AppValidators.nonNegativeNumber(v, l10n),
                            );
                            final saleField = AppTextField(
                              label: l10n.salePriceLabel,
                              controller: _salePriceController,
                              keyboardType: TextInputType.number,
                              validator: (v) =>
                                  AppValidators.nonNegativeNumber(v, l10n),
                            );
                            if (wide) {
                              return Row(
                                children: [
                                  Expanded(child: purchaseField),
                                  const SizedBox(width: 14),
                                  Expanded(child: saleField),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                purchaseField,
                                const SizedBox(height: 14),
                                saleField,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: l10n.lowStockThresholdLabel,
                          controller: _thresholdController,
                          keyboardType: TextInputType.number,
                          validator: (v) =>
                              AppValidators.nonNegativeNumber(v, l10n),
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: '${l10n.notesLabel} (${l10n.optional})',
                          controller: _notesController,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AppButton(
                              label: l10n.cancel,
                              variant: AppButtonVariant.secondary,
                              onPressed: () => context.pop(),
                            ),
                            const SizedBox(width: 12),
                            AppButton(
                              label: widget.isEdit ? l10n.update : l10n.save,
                              isLoading: state.isSubmitting,
                              icon: Icons.check_rounded,
                              onPressed: _submit,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ImagePickerRow extends StatelessWidget {
  const _ImagePickerRow({
    required this.pickedBytes,
    required this.existingSignedUrl,
    required this.onPick,
    required this.onRemove,
  });

  final Uint8List? pickedBytes;
  final String? existingSignedUrl;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasImage =
        pickedBytes != null ||
        (existingSignedUrl != null && existingSignedUrl!.isNotEmpty);

    return Row(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: pickedBytes != null
              ? Image.memory(pickedBytes!, fit: BoxFit.cover)
              : (existingSignedUrl != null && existingSignedUrl!.isNotEmpty)
                  ? Image.network(existingSignedUrl!, fit: BoxFit.cover)
                  : const Icon(
                      Icons.medication_rounded,
                      size: 32,
                      color: AppColors.primary,
                    ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(
                label: hasImage ? l10n.changeImage : l10n.uploadImage,
                variant: AppButtonVariant.secondary,
                compact: true,
                icon: Icons.photo_library_outlined,
                onPressed: onPick,
              ),
              if (hasImage)
                AppButton(
                  label: l10n.removeImage,
                  variant: AppButtonVariant.ghost,
                  compact: true,
                  onPressed: onRemove,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

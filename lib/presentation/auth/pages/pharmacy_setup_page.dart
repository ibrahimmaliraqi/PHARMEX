import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/utils/validators.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_text_field.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/auth/cubit/auth_state.dart';
import 'package:pharmex/presentation/auth/pages/login_page.dart';

class PharmacySetupPage extends StatefulWidget {
  const PharmacySetupPage({super.key, this.isEditing = false});

  final bool isEditing;

  @override
  State<PharmacySetupPage> createState() => _PharmacySetupPageState();
}

class _PharmacySetupPageState extends State<PharmacySetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _licenseController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _nearExpiryController = TextEditingController(text: '90');

  @override
  void initState() {
    super.initState();
    final pharmacy = context.read<AuthCubit>().state.pharmacy;
    if (pharmacy != null) {
      _nameController.text = pharmacy.name;
      _licenseController.text = pharmacy.licenseNumber ?? '';
      _phoneController.text = pharmacy.phone ?? '';
      _addressController.text = pharmacy.address ?? '';
      _cityController.text = pharmacy.city ?? '';
      _nearExpiryController.text = pharmacy.nearExpiryDays.toString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _licenseController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _nearExpiryController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final nearDays = int.tryParse(_nearExpiryController.text.trim()) ?? 90;
    final cubit = context.read<AuthCubit>();
    if (widget.isEditing && cubit.state.pharmacy != null) {
      await cubit.updatePharmacy(
        name: _nameController.text,
        licenseNumber: _licenseController.text,
        phone: _phoneController.text,
        address: _addressController.text,
        city: _cityController.text,
        nearExpiryDays: nearDays,
      );
      if (mounted && cubit.state.error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.pharmacyProfileSaved)),
        );
        if (context.canPop()) context.pop();
      }
    } else {
      await cubit.setupPharmacy(
        name: _nameController.text,
        licenseNumber: _licenseController.text,
        phone: _phoneController.text,
        address: _addressController.text,
        city: _cityController.text,
        nearExpiryDays: nearDays,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.error != null && !state.isBusy) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(ErrorMapper.localizedMessage(l10n, state.error!)),
              backgroundColor: AppColors.danger,
            ),
          );
          context.read<AuthCubit>().clearError();
        }
      },
      builder: (context, state) {
        return AuthPageFrame(
          title: widget.isEditing
              ? l10n.editPharmacyTitle
              : l10n.pharmacySetupTitle,
          subtitle: l10n.pharmacySetupSubtitle,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: l10n.pharmacyNameLabel,
                  controller: _nameController,
                  prefixIcon: Icons.local_pharmacy_outlined,
                  textInputAction: TextInputAction.next,
                  validator: (v) => AppValidators.requiredField(v, l10n),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: '${l10n.licenseNumberLabel} (${l10n.optional})',
                  controller: _licenseController,
                  prefixIcon: Icons.badge_outlined,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: '${l10n.phoneLabel} (${l10n.optional})',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.phone_outlined,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: '${l10n.cityLabel} (${l10n.optional})',
                  controller: _cityController,
                  prefixIcon: Icons.location_city_outlined,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: '${l10n.addressLabel} (${l10n.optional})',
                  controller: _addressController,
                  prefixIcon: Icons.place_outlined,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: l10n.nearExpiryThresholdLabel,
                  controller: _nearExpiryController,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.event_outlined,
                  validator: (v) => AppValidators.positiveInt(v, l10n),
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: l10n.savePharmacyProfile,
                  expanded: true,
                  isLoading: state.isBusy,
                  onPressed: _submit,
                ),
                if (!widget.isEditing) ...[
                  const SizedBox(height: 10),
                  AppButton(
                    label: l10n.signOut,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => context.read<AuthCubit>().signOut(),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/utils/formatters.dart';
import 'package:pharmex/core/utils/validators.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/core/widgets/app_page_header.dart';
import 'package:pharmex/core/widgets/app_status_badge.dart';
import 'package:pharmex/core/widgets/app_text_field.dart';
import 'package:pharmex/core/widgets/confirm_dialog.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/auth/cubit/auth_state.dart';

class UserProfilePage extends StatefulWidget {
  const UserProfilePage({super.key});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _hydrated = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cubit = context.read<AuthCubit>();
    await cubit.updateProfile(
      fullName: _nameController.text,
      phone: _phoneController.text,
    );
    if (mounted && cubit.state.error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.profileUpdated)),
      );
    }
  }

  Future<void> _changePassword() async {
    final l10n = context.l10n;
    final formKey = GlobalKey<FormState>();
    final passwordCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    final authCubit = context.read<AuthCubit>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.changePassword),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  label: l10n.newPasswordLabel,
                  controller: passwordCtrl,
                  obscureText: true,
                  validator: (v) => AppValidators.password(v, l10n),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: l10n.confirmPasswordLabel,
                  controller: confirmCtrl,
                  obscureText: true,
                  validator: (v) => AppValidators.confirmPassword(
                    v,
                    passwordCtrl.text,
                    l10n,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          AppButton(
            label: l10n.cancel,
            variant: AppButtonVariant.ghost,
            compact: true,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppButton(
            label: l10n.save,
            compact: true,
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final ok = await authCubit.updatePassword(passwordCtrl.text);
              if (ok && ctx.mounted) {
                Navigator.of(ctx).pop();
                messenger.showSnackBar(
                  SnackBar(content: Text(l10n.passwordUpdated)),
                );
              }
            },
          ),
        ],
      ),
    );
    passwordCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _signOut() async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.signOutConfirmTitle,
      message: l10n.signOutConfirmMessage,
      confirmLabel: l10n.signOut,
      destructive: true,
    );
    if (ok && mounted) {
      await context.read<AuthCubit>().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;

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
        final profile = state.profile;
        final pharmacy = state.pharmacy;
        final device = state.boundDevice;

        if (profile != null && !_hydrated) {
          _hydrated = true;
          _nameController.text = profile.fullName;
          _phoneController.text = profile.phone ?? '';
        }

        return ListView(
          padding: MediaQuery.sizeOf(context).width >= 720
              ? AppSpacing.pagePaddingDesktop
              : AppSpacing.pagePaddingMobile,
          children: [
            AppPageHeader(
              title: l10n.profileTitle,
              actions: [
                AppButton(
                  label: l10n.signOut,
                  variant: AppButtonVariant.danger,
                  icon: Icons.logout_rounded,
                  compact: true,
                  onPressed: _signOut,
                ),
              ],
            ),
            AppCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.accountSectionTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: l10n.fullNameLabel,
                      controller: _nameController,
                      validator: (v) => AppValidators.requiredField(v, l10n),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: l10n.emailLabel,
                      controller: TextEditingController(
                        text: profile?.email ?? '',
                      ),
                      readOnly: true,
                      enabled: false,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: l10n.phoneLabel,
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          AppButton(
                            label: l10n.changePassword,
                            variant: AppButtonVariant.secondary,
                            onPressed: _changePassword,
                          ),
                          AppButton(
                            label: l10n.editProfile,
                            isLoading: state.isBusy,
                            onPressed: _saveProfile,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (pharmacy != null)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.pharmacySummaryTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppButton(
                          label: l10n.edit,
                          variant: AppButtonVariant.secondary,
                          compact: true,
                          onPressed: () => context.push(
                            '${AppRoutes.pharmacySetup}?edit=true',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      pharmacy.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (pharmacy.city != null || pharmacy.address != null)
                      Text(
                        [pharmacy.city, pharmacy.address]
                            .where((e) => e != null && e.isNotEmpty)
                            .join(' • '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            if (device != null)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.deviceSecuritySection,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppStatusBadge(
                          label: l10n.deviceStatusBound,
                          tone: AppStatusTone.success,
                          icon: Icons.verified_user_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.boundDeviceLabel),
                      trailing: Text(device.deviceName),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.platformLabel),
                      trailing: Text(device.platform),
                    ),
                    if (device.lastVerifiedAt != null)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.lastVerifiedLabel),
                        trailing: Text(
                          AppFormatters.formatDateTime(
                            device.lastVerifiedAt!,
                            localeCode,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

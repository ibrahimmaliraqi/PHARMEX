import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_text_field.dart';
import 'package:pharmex/l10n/app_localizations.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/auth/cubit/auth_state.dart';

class DeviceBlockedPage extends StatefulWidget {
  const DeviceBlockedPage({super.key});

  @override
  State<DeviceBlockedPage> createState() => _DeviceBlockedPageState();
}

class _DeviceBlockedPageState extends State<DeviceBlockedPage> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  void _submitVerify() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().verifyDeviceChange(_otpController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  ErrorMapper.localizedMessage(l10n, state.error!),
                ),
                backgroundColor: AppColors.danger,
              ),
            );
            context.read<AuthCubit>().clearError();
          }
        },
        builder: (context, state) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: AppColors.dangerSoft,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusLg),
                            ),
                            child: const Icon(
                              Icons.phonelink_lock_rounded,
                              size: 32,
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          l10n.deviceBlockedTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l10n.deviceBlockedMessage(
                            state.blockedDeviceName ?? '—',
                          ),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        if (!state.deviceChangeOtpSent) ...[
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusMd),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.mark_email_read_outlined,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    l10n.deviceChangeStepHint,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: l10n.sendDeviceChangeRequest,
                            icon: Icons.send_rounded,
                            isLoading: state.isBusy,
                            expanded: true,
                            onPressed: () =>
                                context.read<AuthCubit>().requestDeviceChange(),
                          ),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusMd),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.verified_outlined,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    l10n.deviceChangeOtpSentMessage(
                                      state.deviceChangeEmail ?? '',
                                    ),
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AppTextField(
                                  label: l10n.otpCodeLabel,
                                  hintText: l10n.otpCodeHint,
                                  controller: _otpController,
                                  prefixIcon: Icons.pin_outlined,
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.done,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(6),
                                  ],
                                  validator: (value) {
                                    final trimmed = (value ?? '').trim();
                                    if (trimmed.length != 6) {
                                      return l10n.invalidOtpCode;
                                    }
                                    return null;
                                  },
                                  onFieldSubmitted: (_) => _submitVerify(),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                AppButton(
                                  label: l10n.verifyDeviceChangeBtn,
                                  icon: Icons.verified_user_outlined,
                                  isLoading: state.isBusy,
                                  expanded: true,
                                  onPressed: _submitVerify,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                AppButton(
                                  label: l10n.resendOtpCode,
                                  variant: AppButtonVariant.secondary,
                                  icon: Icons.refresh_rounded,
                                  isLoading: state.isBusy,
                                  expanded: true,
                                  onPressed: () => context
                                      .read<AuthCubit>()
                                      .requestDeviceChange(),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        TextButton(
                          onPressed: state.isBusy
                              ? null
                              : () => context.read<AuthCubit>().signOut(),
                          child: Text(l10n.signOut),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

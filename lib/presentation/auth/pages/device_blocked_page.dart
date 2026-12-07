import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/utils/validators.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_status_badge.dart';
import 'package:pharmex/core/widgets/app_text_field.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/auth/cubit/auth_state.dart';
import 'package:pharmex/presentation/auth/pages/login_page.dart';

class DeviceBlockedPage extends StatefulWidget {
  const DeviceBlockedPage({super.key});

  @override
  State<DeviceBlockedPage> createState() => _DeviceBlockedPageState();
}

class _DeviceBlockedPageState extends State<DeviceBlockedPage> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.recoverySubmitted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.recoveryRequestSubmitted)),
          );
        } else if (state.recoveryAlreadyPending) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.recoveryRequestAlreadyPending)),
          );
        } else if (state.error != null &&
            !state.isBusy &&
            state.status != AuthStatus.deviceBlocked) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(ErrorMapper.localizedMessage(l10n, state.error!)),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      },
      builder: (context, state) {
        final deviceLabel = state.blockedDeviceName ?? 'Primary Device';
        return AuthPageFrame(
          title: l10n.deviceBlockedTitle,
          subtitle: l10n.deviceBlockedMessage(deviceLabel),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppStatusBadge(
                  label: deviceLabel,
                  tone: AppStatusTone.danger,
                  icon: Icons.phonelink_lock_rounded,
                ),
                const SizedBox(height: 18),
                AppTextField(
                  label: l10n.deviceRecoveryReasonLabel,
                  hintText: l10n.deviceRecoveryReasonHint,
                  controller: _reasonController,
                  maxLines: 3,
                  validator: (v) => AppValidators.requiredField(v, l10n),
                ),
                const SizedBox(height: 18),
                AppButton(
                  label: l10n.submitRecoveryRequest,
                  expanded: true,
                  isLoading: state.isBusy,
                  icon: Icons.lock_reset_rounded,
                  onPressed: () {
                    if (!(_formKey.currentState?.validate() ?? false)) return;
                    context
                        .read<AuthCubit>()
                        .submitDeviceRecoveryRequest(_reasonController.text);
                  },
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: l10n.signOut,
                  variant: AppButtonVariant.secondary,
                  expanded: true,
                  onPressed: () => context.read<AuthCubit>().signOut(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

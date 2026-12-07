import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/l10n/locale_cubit.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/core/theme/app_spacing.dart';
import 'package:pharmex/core/theme/theme_cubit.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/core/widgets/app_page_header.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currentLocale = context.watch<LocaleCubit>().state.languageCode;
    final currentTheme = context.watch<ThemeCubit>().state;

    return ListView(
      padding: MediaQuery.sizeOf(context).width >= 720
          ? AppSpacing.pagePaddingDesktop
          : AppSpacing.pagePaddingMobile,
      children: [
        AppPageHeader(title: l10n.settingsTitle),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.languageSectionTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.languageLabel,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'ar',
                    label: Text(l10n.languageArabic),
                  ),
                  ButtonSegment(
                    value: 'en',
                    label: Text(l10n.languageEnglish),
                  ),
                ],
                selected: {currentLocale},
                onSelectionChanged: (sel) {
                  final next = sel.first;
                  context.read<LocaleCubit>().setLocale(next);
                  context.read<AuthCubit>().syncLocalePreference(next);
                },
              ),
              const SizedBox(height: 12),
              Text(
                l10n.currencyNotice,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.appearanceSectionTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.themeModeLabel,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text(l10n.themeLight),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text(l10n.themeDark),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(l10n.themeSystem),
                  ),
                ],
                selected: {currentTheme},
                onSelectionChanged: (sel) =>
                    context.read<ThemeCubit>().setThemeMode(sel.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.local_pharmacy_outlined),
                title: Text(l10n.editPharmacyTitle),
                trailing: Icon(
                  context.isRtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                ),
                onTap: () =>
                    context.push('${AppRoutes.pharmacySetup}?edit=true'),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(l10n.subscriptionsTitle),
                trailing: Icon(
                  context.isRtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                ),
                onTap: () => context.go(AppRoutes.subscriptions),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline_rounded),
                title: Text(l10n.profileTitle),
                trailing: Icon(
                  context.isRtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                ),
                onTap: () => context.go(AppRoutes.profile),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

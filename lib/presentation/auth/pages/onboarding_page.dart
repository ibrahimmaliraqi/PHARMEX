import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/l10n/locale_cubit.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pageController = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = context.watch<LocaleCubit>().state;

    final slides = [
      (
        icon: Icons.medication_liquid_rounded,
        title: l10n.onboardingTitle1,
        desc: l10n.onboardingDesc1,
      ),
      (
        icon: Icons.qr_code_scanner_rounded,
        title: l10n.onboardingTitle2,
        desc: l10n.onboardingDesc2,
      ),
      (
        icon: Icons.verified_user_rounded,
        title: l10n.onboardingTitle3,
        desc: l10n.onboardingDesc3,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            context.read<LocaleCubit>().toggleLocale(),
                        icon: const Icon(Icons.translate_rounded, size: 18),
                        label: Text(
                          locale.languageCode == 'ar' ? 'English' : 'العربية',
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            context.read<AuthCubit>().completeOnboarding(),
                        child: Text(l10n.skip),
                      ),
                    ],
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: slides.length,
                      onPageChanged: (value) => setState(() => _index = value),
                      itemBuilder: (context, idx) {
                        final item = slides[idx];
                        return Center(
                          child: AppCard(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 88,
                                  height: 88,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Icon(
                                    item.icon,
                                    size: 46,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  item.title,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.headlineMedium,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  item.desc,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      slides.length,
                      (idx) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _index == idx ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _index == idx
                              ? AppColors.primary
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    expanded: true,
                    label: _index == slides.length - 1
                        ? l10n.getStarted
                        : l10n.next,
                    icon: _index == slides.length - 1
                        ? Icons.arrow_forward_rounded
                        : null,
                    onPressed: () {
                      if (_index < slides.length - 1) {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                        );
                      } else {
                        context.read<AuthCubit>().completeOnboarding();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

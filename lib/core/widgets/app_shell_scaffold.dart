import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/l10n/locale_cubit.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/core/theme/app_colors.dart';
import 'package:pharmex/core/widgets/app_status_badge.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/auth/cubit/auth_state.dart';

class _NavItem {
  const _NavItem({
    required this.route,
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String route;
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class AppShellScaffold extends StatelessWidget {
  const AppShellScaffold({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  final String currentLocation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;

    final primaryItems = [
      _NavItem(
        route: AppRoutes.dashboard,
        label: l10n.navDashboard,
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
      ),
      _NavItem(
        route: AppRoutes.medicines,
        label: l10n.navMedicines,
        icon: Icons.medication_outlined,
        activeIcon: Icons.medication_rounded,
      ),
      _NavItem(
        route: AppRoutes.pos,
        label: l10n.navPos,
        icon: Icons.point_of_sale_outlined,
        activeIcon: Icons.point_of_sale_rounded,
      ),
      _NavItem(
        route: AppRoutes.inventory,
        label: l10n.navInventory,
        icon: Icons.inventory_2_outlined,
        activeIcon: Icons.inventory_2_rounded,
      ),
      _NavItem(
        route: AppRoutes.reports,
        label: l10n.navReports,
        icon: Icons.analytics_outlined,
        activeIcon: Icons.analytics_rounded,
      ),
    ];

    final secondaryItems = [
      _NavItem(
        route: AppRoutes.expiry,
        label: l10n.navExpiry,
        icon: Icons.event_busy_outlined,
        activeIcon: Icons.event_busy_rounded,
      ),
      _NavItem(
        route: AppRoutes.salesHistory,
        label: l10n.navSalesHistory,
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
      ),
      _NavItem(
        route: AppRoutes.subscriptions,
        label: l10n.navSubscriptions,
        icon: Icons.workspace_premium_outlined,
        activeIcon: Icons.workspace_premium_rounded,
      ),
      _NavItem(
        route: AppRoutes.profile,
        label: l10n.navProfile,
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
      ),
      _NavItem(
        route: AppRoutes.settings,
        label: l10n.navSettings,
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings_rounded,
      ),
    ];

    int selectedPrimaryIndex = primaryItems.indexWhere(
      (item) => currentLocation.startsWith(item.route),
    );
    if (selectedPrimaryIndex < 0) selectedPrimaryIndex = 0;

    final isDesktop = width >= AppConstants.tabletBreakpoint;
    final isTablet =
        width >= AppConstants.mobileBreakpoint &&
        width < AppConstants.tabletBreakpoint;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        final pharmacyName = authState.pharmacy?.name ?? l10n.appName;
        final isSubActive = authState.hasActiveSubscription;

        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                _DesktopSidebar(
                  pharmacyName: pharmacyName,
                  isSubActive: isSubActive,
                  currentLocation: currentLocation,
                  primaryItems: primaryItems,
                  secondaryItems: secondaryItems,
                ),
                Expanded(
                  child: Column(
                    children: [
                      _TopBar(
                        pharmacyName: pharmacyName,
                        isSubActive: isSubActive,
                        showMenuButton: false,
                      ),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1360),
                            child: child,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        if (isTablet) {
          final allItems = [...primaryItems, ...secondaryItems];
          final railIdx = allItems.indexWhere(
            (item) => currentLocation.startsWith(item.route),
          );
          return Scaffold(
            body: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: BorderDirectional(
                      end: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.border,
                      ),
                    ),
                  ),
                  child: NavigationRail(
                    selectedIndex: railIdx >= 0 ? railIdx : 0,
                    labelType: NavigationRailLabelType.all,
                    backgroundColor: theme.colorScheme.surface,
                    indicatorColor: isDark
                        ? AppColors.primaryDark
                        : AppColors.primaryLight,
                    onDestinationSelected: (idx) =>
                        context.go(allItems[idx].route),
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: _BrandBadge(),
                    ),
                    destinations: allItems
                        .map(
                          (item) => NavigationRailDestination(
                            icon: Icon(item.icon),
                            selectedIcon: Icon(item.activeIcon),
                            label: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _TopBar(
                        pharmacyName: pharmacyName,
                        isSubActive: isSubActive,
                        showMenuButton: false,
                      ),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // Mobile Layout
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 8,
            title: Row(
              children: [
                _BrandBadge(size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    pharmacyName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            actions: [
              _SubscriptionStatusPill(isActive: isSubActive),
              const SizedBox(width: 4),
              const _QuickLanguageButton(),
              const SizedBox(width: 4),
            ],
          ),
          drawer: Drawer(
            child: SafeArea(
              child: _MobileDrawerContent(
                pharmacyName: pharmacyName,
                userEmail: authState.profile?.email ?? '',
                currentLocation: currentLocation,
                items: [...primaryItems, ...secondaryItems],
              ),
            ),
          ),
          body: child,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: selectedPrimaryIndex,
              onDestinationSelected: (idx) =>
                  context.go(primaryItems[idx].route),
              destinations: primaryItems
                  .map(
                    (item) => NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.activeIcon),
                      label: item.label,
                    ),
                  )
                  .toList(),
            ),
          ),
        );
      },
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.pharmacyName,
    required this.isSubActive,
    required this.currentLocation,
    required this.primaryItems,
    required this.secondaryItems,
  });

  final String pharmacyName;
  final bool isSubActive;
  final String currentLocation;
  final List<_NavItem> primaryItems;
  final List<_NavItem> secondaryItems;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = context.l10n;

    return Container(
      width: 256,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: BorderDirectional(
          end: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.border,
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
            child: Row(
              children: [
                const _BrandBadge(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.appName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                      Text(
                        pharmacyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              children: [
                ...primaryItems.map(
                  (item) => _SidebarTile(
                    item: item,
                    selected: currentLocation.startsWith(item.route),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(),
                ),
                ...secondaryItems.map(
                  (item) => _SidebarTile(
                    item: item,
                    selected: currentLocation.startsWith(item.route),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: _SubscriptionStatusPill(
              isActive: isSubActive,
              expanded: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.item,
    required this.selected,
  });

  final _NavItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selectedBg = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final selectedFg = isDark ? AppColors.primaryLight : AppColors.primaryDark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? selectedBg : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.go(item.route),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(
                  selected ? item.activeIcon : item.icon,
                  size: 20,
                  color: selected
                      ? selectedFg
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected
                          ? selectedFg
                          : theme.colorScheme.onSurface,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.pharmacyName,
    required this.isSubActive,
    required this.showMenuButton,
  });

  final String pharmacyName;
  final bool isSubActive;
  final bool showMenuButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.border,
          ),
        ),
      ),
      child: Row(
        children: [
          if (showMenuButton) ...[
            IconButton(
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              pharmacyName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
          ),
          _SubscriptionStatusPill(isActive: isSubActive),
          const SizedBox(width: 8),
          const _QuickLanguageButton(),
          const SizedBox(width: 6),
          IconButton(
            tooltip: context.l10n.navProfile,
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.go(AppRoutes.profile),
          ),
        ],
      ),
    );
  }
}

class _MobileDrawerContent extends StatelessWidget {
  const _MobileDrawerContent({
    required this.pharmacyName,
    required this.userEmail,
    required this.currentLocation,
    required this.items,
  });

  final String pharmacyName;
  final String userEmail;
  final String currentLocation;
  final List<_NavItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const _BrandBadge(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pharmacyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      userEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final selected = currentLocation.startsWith(item.route);
              return ListTile(
                selected: selected,
                selectedTileColor: AppColors.primaryLight.withValues(alpha: 0.45),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(selected ? item.activeIcon : item.icon),
                title: Text(item.label),
                onTap: () {
                  Navigator.of(context).pop();
                  context.go(item.route);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BrandBadge extends StatelessWidget {
  const _BrandBadge({this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        Icons.local_pharmacy_rounded,
        color: Colors.white,
        size: size * 0.58,
      ),
    );
  }
}

class _SubscriptionStatusPill extends StatelessWidget {
  const _SubscriptionStatusPill({
    required this.isActive,
    this.expanded = false,
  });

  final bool isActive;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => context.go(AppRoutes.subscriptions),
      child: SizedBox(
        width: expanded ? double.infinity : null,
        child: AppStatusBadge(
          label: isActive
              ? l10n.subscriptionActiveBadge
              : l10n.subscriptionExpiredBadge,
          tone: isActive ? AppStatusTone.success : AppStatusTone.warning,
          icon: isActive
              ? Icons.verified_outlined
              : Icons.warning_amber_rounded,
        ),
      ),
    );
  }
}

class _QuickLanguageButton extends StatelessWidget {
  const _QuickLanguageButton();

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleCubit>().state;
    final nextLabel = locale.languageCode == 'ar' ? 'EN' : 'ع';
    return OutlinedButton(
      onPressed: () {
        final localeCubit = context.read<LocaleCubit>();
        final nextCode = locale.languageCode == 'ar' ? 'en' : 'ar';
        localeCubit.setLocale(nextCode);
        context.read<AuthCubit>().syncLocalePreference(nextCode);
      },
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(42, 34),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      child: Text(nextLabel),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/models/models.dart';
import '../../core/api/api_client.dart';
import 'logout_confirm.dart';

final sidebarLogoProvider = FutureProvider<String?>((ref) async {
  try {
    final data = await apiClient.getBranding();
    return data['logoUrl']?.toString();
  } catch (_) {
    return null;
  }
});

class _NavItem {
  final String label;
  final IconData icon;
  final String route;
  final List<UserRole> roles;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.route,
    required this.roles,
  });
}

const _navItems = [
  _NavItem(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: '/dashboard',
    roles: [UserRole.ADMIN],
  ),
  _NavItem(
    label: 'Calendar',
    icon: Icons.calendar_month_outlined,
    route: '/calendar',
    roles: [UserRole.ADMIN, UserRole.RECEPTION, UserRole.STAFF],
  ),
  _NavItem(
    label: 'Services',
    icon: Icons.content_cut_outlined,
    route: '/services',
    roles: [UserRole.ADMIN, UserRole.RECEPTION, UserRole.STAFF],
  ),
  _NavItem(
    label: 'Clients',
    icon: Icons.people_outline,
    route: '/clients',
    roles: [UserRole.ADMIN, UserRole.RECEPTION, UserRole.STAFF],
  ),
  _NavItem(
    label: 'Analytics',
    icon: Icons.bar_chart_outlined,
    route: '/analytics',
    roles: [UserRole.ADMIN],
  ),
  _NavItem(
    label: 'Settings',
    icon: Icons.settings_outlined,
    route: '/settings',
    roles: [UserRole.ADMIN],
  ),
];

const _superAdminItems = [
  _NavItem(
    label: 'Tenants',
    icon: Icons.business_outlined,
    route: '/admin/tenants',
    roles: [UserRole.SUPERADMIN],
  ),
];

final sidebarExpandedProvider = StateProvider<bool>((ref) => true);

class AppSidebar extends ConsumerWidget {

  final bool showHeader;

  const AppSidebar({super.key, this.showHeader = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final expanded = showHeader ? ref.watch(sidebarExpandedProvider) : true;
    final location = GoRouterState.of(context).matchedLocation;

    if (user == null) return const SizedBox.shrink();

    final items = user.role == UserRole.SUPERADMIN
        ? _superAdminItems
        : _navItems;
    final visibleItems = items
        .where((i) => i.roles.contains(user.role))
        .toList();

    final logoAsync = ref.watch(sidebarLogoProvider);
    final logoUrl = logoAsync.valueOrNull;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: showHeader ? (expanded ? 220 : 64) : double.infinity,
      color: AppColors.sidebar,
      child: Column(
        children: [
          if (showHeader) ...[

            Container(
              height: 64,
              padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 8),
              child: Row(
                mainAxisAlignment: expanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  if (expanded) ...[
                    SalonLogo(logoUrl: logoUrl),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        user.salonName ?? 'SalonPro',
                        style: const TextStyle(
                          color: AppColors.foreground,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  IconButton(
                    onPressed: () {
                      ref.read(sidebarExpandedProvider.notifier).state =
                          !expanded;
                    },
                    icon: Icon(
                      expanded ? Icons.chevron_left : Icons.menu,
                      color: AppColors.mutedForeground,
                      size: 20,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.border, height: 1),
          ],

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: visibleItems.map((item) {
                final isActive = location.startsWith(item.route);
                return _SidebarNavItem(
                  item: item,
                  isActive: isActive,
                  expanded: expanded,
                  onTap: () => context.go(item.route),
                );
              }).toList(),
            ),
          ),
          const Divider(color: AppColors.border, height: 1),

          Padding(
            padding: const EdgeInsets.all(8),
            child: _UserFooter(user: user, expanded: expanded),
          ),
        ],
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  final _NavItem item;
  final bool isActive;
  final bool expanded;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.item,
    required this.isActive,
    required this.expanded,
    required this.onTap,
  });

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isActive
        ? AppColors.sidebarPrimary.withOpacity(0.15)
        : _hovered
        ? AppColors.secondary
        : Colors.transparent;
    final iconColor = widget.isActive
        ? AppColors.sidebarPrimary
        : _hovered
        ? AppColors.foreground
        : AppColors.mutedForeground;
    final textColor = widget.isActive
        ? AppColors.sidebarPrimary
        : _hovered
        ? AppColors.foreground
        : AppColors.mutedForeground;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          padding: EdgeInsets.symmetric(
            horizontal: widget.expanded ? 12 : 8,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: widget.isActive
                ? Border.all(
                    color: AppColors.sidebarPrimary.withOpacity(0.3),
                    width: 1,
                  )
                : null,
          ),
          child: Row(
            mainAxisAlignment: widget.expanded
                ? MainAxisAlignment.start
                : MainAxisAlignment.center,
            children: [
              Icon(widget.item.icon, color: iconColor, size: 20),
              if (widget.expanded) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.item.label,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: widget.isActive
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _UserFooter extends ConsumerWidget {
  final User user;
  final bool expanded;

  const _UserFooter({required this.user, required this.expanded});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: AppColors.sidebarPrimary,
          child: Text(
            user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (expanded) ...[
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    color: AppColors.foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  user.role.name,
                  style: const TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => confirmLogout(context, ref),
            icon: const Icon(
              Icons.logout,
              size: 18,
              color: AppColors.mutedForeground,
            ),
            tooltip: 'Logout',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ],
      ],
    );
  }
}

class SalonLogo extends StatelessWidget {
  final String? logoUrl;
  const SalonLogo({super.key, this.logoUrl});

  @override
  Widget build(BuildContext context) {
    if (logoUrl != null && logoUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.network(
          fixMediaUrl(logoUrl!),
          width: 28,
          height: 28,
          fit: BoxFit.contain,
          errorBuilder: (ctx, obj, stack) =>
              const Icon(Icons.cut, color: AppColors.sidebarPrimary, size: 24),
        ),
      );
    }
    return const Icon(Icons.cut, color: AppColors.sidebarPrimary, size: 24);
  }
}

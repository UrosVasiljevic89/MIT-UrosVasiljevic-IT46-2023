import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/models/models.dart';
import 'app_sidebar.dart';
import 'logout_confirm.dart';
import 'embed_code_dialog.dart';

class AppScaffold extends ConsumerWidget {
  final Widget child;
  final String title;
  final List<Widget>? actions;

  const AppScaffold({
    super.key,
    required this.child,
    required this.title,
    this.actions,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWide = MediaQuery.of(context).size.width >= 768;
    final user = ref.watch(currentUserProvider);

    if (user?.role == UserRole.SUPERADMIN) {

      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.sidebar,
          title: Text(
            title,
            style: const TextStyle(
              color: AppColors.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
          actions: [
            if (actions != null) ...actions!,
            IconButton(
              icon: const Icon(Icons.logout, color: AppColors.mutedForeground),
              onPressed: () => confirmLogout(context, ref),
            ),
          ],
        ),
        body: child,
      );
    }

    if (isWide) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            const AppSidebar(),
            const VerticalDivider(
              color: AppColors.border,
              width: 1,
              thickness: 1,
            ),
            Expanded(
              child: Column(
                children: [
                  _TopBar(title: title, actions: actions),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.sidebar,
          title: Text(
            title,
            style: const TextStyle(
              color: AppColors.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
          actions: [if (actions != null) ...actions!, const ShareEmbedButton()],
          iconTheme: const IconThemeData(color: AppColors.mutedForeground),
        ),
        drawer: const Drawer(
          backgroundColor: AppColors.sidebar,
          child: _MobileDrawerContent(),
        ),
        body: child,
      );
    }
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final List<Widget>? actions;

  const _TopBar({required this.title, this.actions});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.foreground,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          if (actions != null) ...actions!,
          const ShareEmbedButton(),
        ],
      ),
    );
  }
}

class _MobileDrawerContent extends ConsumerWidget {
  const _MobileDrawerContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();
    final logoUrl = ref.watch(sidebarLogoProvider).valueOrNull;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SalonLogo(logoUrl: logoUrl),
                const SizedBox(width: 10),
                Text(
                  user.salonName ?? 'SalonPro',
                  style: const TextStyle(
                    color: AppColors.foreground,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.border, height: 1),
          const Expanded(child: AppSidebar(showHeader: false)),
        ],
      ),
    );
  }
}

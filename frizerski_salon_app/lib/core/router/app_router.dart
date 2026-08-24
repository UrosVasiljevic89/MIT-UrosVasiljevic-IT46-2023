import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_provider.dart';
import '../models/models.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/reset_password_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/calendar/calendar_screen.dart';
import '../../features/clients/clients_screen.dart';
import '../../features/clients/client_detail_screen.dart';
import '../../features/services/services_screen.dart';
import '../../features/analytics/analytics_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/admin/admin_tenants_screen.dart';
import '../../features/admin/admin_tenant_staff_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: GoRouterRefreshStream(ref, authState),
    redirect: (context, state) {
      final isAuth = authState.status == AuthStatus.authenticated;
      final isUnknown = authState.status == AuthStatus.unknown;
      final location = state.matchedLocation;

      if (isUnknown) return null;

      final authRoutes = ['/login', '/forgot-password', '/reset-password'];
      final isAuthRoute = authRoutes.any((r) => location.startsWith(r));

      if (!isAuth && !isAuthRoute) return '/login';
      if (isAuth && isAuthRoute) {
        final user = authState.user;
        if (user == null) return '/login';
        return _defaultRoute(user.role);
      }
      if (isAuth) {
        final user = authState.user;
        if (user != null &&
            user.role == UserRole.RECEPTION &&
            (location.startsWith('/dashboard') ||
                location.startsWith('/analytics') ||
                location.startsWith('/settings'))) {
          return _defaultRoute(user.role);
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) {
          final token = state.uri.queryParameters['token'] ?? '';
          return ResetPasswordScreen(token: token);
        },
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/calendar',
        builder: (context, state) => const CalendarScreen(),
      ),
      GoRoute(
        path: '/clients',
        builder: (context, state) => const ClientsScreen(),
      ),
      GoRoute(
        path: '/clients/:id',
        builder: (context, state) =>
            ClientDetailScreen(clientId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/services',
        builder: (context, state) => const ServicesScreen(),
      ),
      GoRoute(
        path: '/analytics',
        builder: (context, state) => const AnalyticsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/admin/tenants',
        builder: (context, state) => const AdminTenantsScreen(),
      ),
      GoRoute(
        path: '/admin/tenants/:id/staff',
        builder: (context, state) => AdminTenantStaffScreen(
          tenantId: state.pathParameters['id']!,
          tenantName: state.extra as String?,
        ),
      ),
    ],
  );
});

String _defaultRoute(UserRole role) {
  switch (role) {
    case UserRole.SUPERADMIN:
      return '/admin/tenants';
    case UserRole.STAFF:
    case UserRole.RECEPTION:
      return '/calendar';
    default:
      return '/dashboard';
  }
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Ref ref, AuthState state) {
    ref.listen<AuthState>(authProvider, (prev, next) {
      notifyListeners();
    });
  }
}

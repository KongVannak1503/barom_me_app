import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/route_names.dart';
import '../screens/auth/login_screen.dart';
import '../screens/attendance/my_attendance_screen.dart';
import '../screens/leaves/my_leaves_screen.dart';
import '../screens/outside_work/create_outside_work_screen.dart';
import '../screens/outside_work/my_outside_work_screen.dart';
import '../models/payslip.dart';
import '../screens/payslips/my_payslips_screen.dart';
import '../screens/payslips/payslip_detail_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/settings/telegram_connect_screen.dart';
import '../screens/settings/set_pin_screen.dart';
import '../screens/settings/change_password_screen.dart';
import '../widgets/common/app_shell.dart';
import '../services/api_constants.dart';
import '../services/auth_interceptor.dart';
import '../services/safe_secure_storage.dart';

final _storage = SafeSecureStorage.instance;

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/attendance',
    refreshListenable: AuthInterceptor.sessionExpired,
    redirect: (context, state) async {
      final token = await _storage.read(key: ApiConstants.tokenKey);
      final isLoginRoute = state.matchedLocation == '/login';
      if (token == null && !isLoginRoute) return '/login';
      if (token != null && isLoginRoute) return '/attendance';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (_, __, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/attendance',
            pageBuilder: (_, __) => const NoTransitionPage(
              child: MyAttendanceScreen(),
            ),
          ),
          GoRoute(
            path: '/leaves',
            pageBuilder: (_, __) => const NoTransitionPage(
              child: MyLeavesScreen(),
            ),
          ),
          GoRoute(
            path: '/outside-work',
            name: RouteNames.outsideWork,
            pageBuilder: (_, __) => const NoTransitionPage(
              child: MyOutsideWorkScreen(),
            ),
            routes: [
              GoRoute(
                path: 'new',
                name: RouteNames.outsideWorkNew,
                builder: (_, __) => const CreateOutsideWorkScreen(),
              ),
            ],
          ),
          GoRoute(
            path: '/payslips',
            name: RouteNames.payslips,
            pageBuilder: (_, __) => const NoTransitionPage(
              child: MyPayslipsScreen(),
            ),
            routes: [
              GoRoute(
                path: ':id',
                name: RouteNames.payslipDetail,
                builder: (_, state) => PayslipDetailScreen(
                  payslipId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
                  summary: state.extra is Payslip ? state.extra as Payslip : null,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (_, __) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
            routes: [
              GoRoute(
                path: 'telegram',
                builder: (_, __) => const TelegramConnectScreen(),
              ),
              GoRoute(
                path: 'app-lock',
                builder: (_, __) => const SetPinScreen(),
              ),
              GoRoute(
                path: 'change-password',
                builder: (_, __) => const ChangePasswordScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

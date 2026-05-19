import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maalem/features/security/presentation/auth_wrapper.dart';
import 'package:maalem/features/security/presentation/security_settings_screen.dart';
import 'package:maalem/features/dashboard/presentation/dashboard_screen.dart';
import 'package:maalem/features/workers/presentation/workers_screen.dart';
import 'package:maalem/features/workers/presentation/worker_profile_screen.dart';
import 'package:maalem/features/chantiers/presentation/chantiers_screen.dart';
import 'package:maalem/features/chantiers/presentation/chantier_details_screen.dart';
import 'package:maalem/features/tracking/presentation/daily_tracking_screen.dart';
import 'package:maalem/features/tracking/presentation/payout_screen.dart';
import 'package:maalem/features/tracking/presentation/global_tracking_screen.dart';
import 'package:maalem/features/tracking/presentation/weekly_ledger_screen.dart';
import 'package:maalem/features/settings/presentation/settings_screen.dart';
import 'package:maalem/features/settings/presentation/settlement_cycle_screen.dart';
import 'package:maalem/features/backup/presentation/backup_restore_screen.dart';
import 'package:maalem/features/profile/presentation/profile_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maalem/features/dashboard/presentation/reports_screen.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();
final shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) => GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/',
  routes: [
    // Detail screens pushed to ROOT (to hide bottom bar)
    GoRoute(
      path: '/chantier/:id',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => ChantierDetailsScreen(
        workshopId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/worker/profile',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final extras = state.extra as Map<String, dynamic>?;
        final worker = extras?['worker'];
        if (worker == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: Colors.indigo),
            ),
          );
        }
        return WorkerProfileScreen(
          worker: worker,
          avatarColor: extras?['avatarColor'] ?? Colors.blue,
        );
      },
    ),
    GoRoute(
      path: '/tracking/:chantierId/daily',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => DailyTrackingScreen(
        workshopId: state.pathParameters['chantierId']!,
        date: state.uri.queryParameters['date'] ?? DateTime.now().toIso8601String().split('T')[0],
      ),
    ),
    GoRoute(
      path: '/tracking/ledger',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const WeeklyLedgerScreen(),
    ),
    GoRoute(
      path: '/tracking/:chantierId/payout',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => PayoutScreen(
        workshopId: state.pathParameters['chantierId']!,
      ),
    ),

    GoRoute(
      path: '/security',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const SecuritySettingsScreen(),
    ),

    ShellRoute(
      navigatorKey: shellNavigatorKey,
      builder: (context, state, child) => AuthWrapper(child: child),
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (context, state) => const NoTransitionPage(child: DashboardScreen()),
        ),
        GoRoute(
          path: '/chantiers',
          pageBuilder: (context, state) => const NoTransitionPage(child: ChantiersScreen()),
        ),
        GoRoute(
          path: '/tracking',
          pageBuilder: (context, state) => const NoTransitionPage(child: GlobalTrackingScreen()),
        ),
        GoRoute(
          path: '/workers',
          pageBuilder: (context, state) => const NoTransitionPage(child: WorkersScreen()),
        ),
        GoRoute(
          path: '/settings',
          pageBuilder: (context, state) => const NoTransitionPage(child: SettingsScreen()),
        ),
        GoRoute(
          path: '/settlement-cycle',
          pageBuilder: (context, state) => const NoTransitionPage(child: SettlementCycleScreen()),
        ),
        GoRoute(
          path: '/backup-restore',
          pageBuilder: (context, state) => const NoTransitionPage(child: BackupRestoreScreen()),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (context, state) => const NoTransitionPage(child: ProfileScreen()),
        ),
        GoRoute(
          path: '/reports',
          pageBuilder: (context, state) => const NoTransitionPage(child: ReportsScreen()),
        ),
      ],
    ),
  ],
));

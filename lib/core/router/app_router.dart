import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maalem/core/widgets/main_scaffold.dart';
import 'package:maalem/features/dashboard/presentation/dashboard_screen.dart';
import 'package:maalem/features/workers/presentation/workers_screen.dart';
import 'package:maalem/features/chantiers/presentation/chantiers_screen.dart';
import 'package:maalem/features/chantiers/presentation/chantier_details_screen.dart';
import 'package:maalem/features/tracking/presentation/daily_tracking_screen.dart';
import 'package:maalem/features/tracking/presentation/payout_screen.dart';
import 'package:maalem/features/tracking/presentation/global_tracking_screen.dart';
import 'package:maalem/features/tracking/presentation/weekly_ledger_screen.dart';
import 'package:maalem/features/settings/presentation/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maalem/features/dashboard/presentation/reports_screen.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();
final shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) => GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/',
  routes: [
    ShellRoute(
      navigatorKey: shellNavigatorKey,
      builder: (context, state, child) => MainScaffold(child: child),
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
          path: '/reports',
          pageBuilder: (context, state) => const NoTransitionPage(child: ReportsScreen()),
        ),
        GoRoute(
          path: '/chantier/:id',
          builder: (context, state) => ChantierDetailsScreen(
            workshopId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: '/tracking/:chantierId/daily',
          builder: (context, state) => DailyTrackingScreen(
            workshopId: state.pathParameters['chantierId']!,
            date: state.uri.queryParameters['date'] ?? DateTime.now().toIso8601String().split('T')[0],
          ),
        ),
        GoRoute(
          path: '/tracking/ledger',
          builder: (context, state) => const WeeklyLedgerScreen(),
        ),
        GoRoute(
          path: '/tracking/:chantierId/payout',
          builder: (context, state) => PayoutScreen(
            workshopId: state.pathParameters['chantierId']!,
          ),
        ),
      ],
    ),
  ],
));

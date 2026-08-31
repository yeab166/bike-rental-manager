import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/bikes/presentation/pages/bike_add_page.dart';
import '../features/bikes/presentation/pages/bike_edit_page.dart';
import '../features/bikes/presentation/pages/bike_list_page.dart';
import '../features/backup/presentation/pages/backup_history_page.dart';
import '../features/backup/presentation/pages/backup_location_page.dart';
import '../features/backup/presentation/pages/backup_settings_page.dart';
import '../features/backup/presentation/pages/restore_database_page.dart';
import '../features/business_setup/presentation/pages/business_setup_page.dart';
import '../features/dashboard/presentation/pages/dashboard_page.dart';
import '../features/history/presentation/pages/rental_history_detail_page.dart';
import '../features/history/presentation/pages/rental_history_page.dart';
import '../features/rentals/presentation/pages/rental_details_page.dart';
import '../features/rentals/presentation/pages/rental_finish_page.dart';
import '../features/rentals/presentation/pages/rental_list_page.dart';
import '../features/rentals/presentation/pages/rental_new_page.dart';
import '../features/reports/presentation/pages/bike_statistics_page.dart';
import '../features/reports/presentation/pages/daily_report_page.dart';
import '../features/reports/presentation/pages/monthly_report_page.dart';
import '../features/reports/presentation/pages/reports_home_page.dart';
import '../features/reports/presentation/pages/weekly_report_page.dart';
import '../features/settings/presentation/pages/about_page.dart';
import '../features/settings/presentation/pages/edit_business_information_page.dart';
import '../features/settings/presentation/pages/settings_home_page.dart';

/// Application routing configuration.
class AppRoutes {
  AppRoutes._();

  static const String init = '/';

  /// Root router for the application shell.
  static GoRouter createRouter() {
    return GoRouter(
      initialLocation: init,
      routes: [
        GoRoute(
          path: init,
          name: 'init',
          builder: (context, state) => const DashboardPage(),
        ),
        GoRoute(
          path: '/dashboard',
          name: 'dashboard',
          builder: (context, state) => const DashboardPage(),
        ),
        GoRoute(
          path: '/bikes',
          name: 'bike-list',
          builder: (context, state) => const BikeListPage(),
        ),
        GoRoute(
          path: '/bikes/add',
          name: 'bike-add',
          builder: (context, state) => const BikeAddPage(),
        ),
        GoRoute(
          path: '/bikes/:id/edit',
          name: 'bike-edit',
          builder: (context, state) {
            final bikeId = int.tryParse(state.pathParameters['id'] ?? '');
            if (bikeId == null) {
              return const Scaffold(
                body: Center(child: Text('Invalid bike id.')),
              );
            }

            return BikeEditPage(bikeId: bikeId);
          },
        ),
        GoRoute(
          path: '/rentals',
          name: 'rental-list',
          builder: (context, state) => const RentalListPage(),
        ),
        GoRoute(
          path: '/rentals/new',
          name: 'rental-add',
          builder: (context, state) => const RentalNewPage(),
        ),
        GoRoute(
          path: '/rentals/:id',
          name: 'rental-details',
          builder: (context, state) {
            final rentalId = int.tryParse(state.pathParameters['id'] ?? '');
            if (rentalId == null) {
              return const Scaffold(
                body: Center(child: Text('Invalid rental id.')),
              );
            }

            return RentalDetailsPage(rentalId: rentalId);
          },
        ),
        GoRoute(
          path: '/rentals/:id/finish',
          name: 'rental-finish',
          builder: (context, state) {
            final rentalId = int.tryParse(state.pathParameters['id'] ?? '');
            if (rentalId == null) {
              return const Scaffold(
                body: Center(child: Text('Invalid rental id.')),
              );
            }

            return RentalFinishPage(rentalId: rentalId);
          },
        ),
        GoRoute(
          path: '/history',
          name: 'rental-history',
          builder: (context, state) => const RentalHistoryPage(),
        ),
        GoRoute(
          path: '/history/:id',
          name: 'rental-history-detail',
          builder: (context, state) {
            final rentalId = int.tryParse(state.pathParameters['id'] ?? '');
            if (rentalId == null) {
              return const Scaffold(
                body: Center(child: Text('Invalid rental id.')),
              );
            }

            return RentalHistoryDetailPage(rentalId: rentalId);
          },
        ),
        GoRoute(
          path: '/reports',
          name: 'reports-home',
          builder: (context, state) => const ReportsHomePage(),
        ),
        GoRoute(
          path: '/reports/daily',
          name: 'reports-daily',
          builder: (context, state) => const DailyReportPage(),
        ),
        GoRoute(
          path: '/reports/weekly',
          name: 'reports-weekly',
          builder: (context, state) => const WeeklyReportPage(),
        ),
        GoRoute(
          path: '/reports/monthly',
          name: 'reports-monthly',
          builder: (context, state) => const MonthlyReportPage(),
        ),
        GoRoute(
          path: '/reports/bikes',
          name: 'reports-bikes',
          builder: (context, state) => const BikeStatisticsPage(),
        ),
        GoRoute(
          path: '/settings',
          name: 'settings',
          builder: (context, state) => const SettingsHomePage(),
        ),
        GoRoute(
          path: '/settings/business',
          name: 'settings-business',
          builder: (context, state) => const EditBusinessInformationPage(),
        ),
        GoRoute(
          path: '/settings/about',
          name: 'settings-about',
          builder: (context, state) => const AboutPage(),
        ),
        GoRoute(
          path: '/business-setup',
          name: 'business-setup',
          builder: (context, state) => const BusinessSetupPage(),
        ),
        GoRoute(
          path: '/backup',
          name: 'backup-settings',
          builder: (context, state) => const BackupSettingsPage(),
        ),
        GoRoute(
          path: '/backup/history',
          name: 'backup-history',
          builder: (context, state) => const BackupHistoryPage(),
        ),
        GoRoute(
          path: '/backup/location',
          name: 'backup-location',
          builder: (context, state) => const BackupLocationPage(),
        ),
        GoRoute(
          path: '/backup/restore',
          name: 'backup-restore',
          builder: (context, state) => const RestoreDatabasePage(),
        ),
      ],
    );
  }
}

/// Singleton router instance used by [BikeRentalManagerApp].
final GoRouter appRouter = AppRoutes.createRouter();

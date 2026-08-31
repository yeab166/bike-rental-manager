import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bikes/data/repositories/bike_repository_impl.dart';
import '../../../bikes/domain/repositories/bike_repository.dart';
import '../../../business_setup/data/repositories/settings_repository_impl.dart';
import '../../../business_setup/domain/entities/settings_entity.dart';
import '../../../business_setup/domain/repositories/settings_repository.dart';
import '../../../rentals/data/repositories/rental_repository_impl.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';
import '../../data/repositories/report_repository_impl.dart';
import '../../domain/repositories/report_repository.dart';

final settingsRepositoryProviderForReports = Provider<SettingsRepository>((
  ref,
) {
  return SettingsRepositoryImpl();
});

final bikeRepositoryProviderForReports = Provider<BikeRepository>((ref) {
  return BikeRepositoryImpl();
});

final rentalRepositoryProviderForReports = Provider<RentalRepository>((ref) {
  return RentalRepositoryImpl();
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepositoryImpl(
    rentalRepository: ref.watch(rentalRepositoryProviderForReports),
    bikeRepository: ref.watch(bikeRepositoryProviderForReports),
  );
});

final settingsForReportsProvider = FutureProvider<SettingsEntity?>((ref) async {
  final repo = ref.watch(settingsRepositoryProviderForReports);
  return repo.getSettings();
});

class ReportsFilters {
  const ReportsFilters({
    required this.selectedDate,
    required this.startOfWeek,
    required this.endOfWeek,
    required this.year,
    required this.month,
  });

  final DateTime selectedDate;
  final DateTime startOfWeek;
  final DateTime endOfWeek;
  final int year;
  final int month;

  ReportsFilters copyWith({
    DateTime? selectedDate,
    DateTime? startOfWeek,
    DateTime? endOfWeek,
    int? year,
    int? month,
  }) {
    return ReportsFilters(
      selectedDate: selectedDate ?? this.selectedDate,
      startOfWeek: startOfWeek ?? this.startOfWeek,
      endOfWeek: endOfWeek ?? this.endOfWeek,
      year: year ?? this.year,
      month: month ?? this.month,
    );
  }
}

class ReportsController extends StateNotifier<AsyncValue<ReportsFilters>> {
  ReportsController() : super(const AsyncValue.loading()) {
    _init();
  }

  Future<void> _init() async {
    final now = DateTime.now();
    state = AsyncValue.data(
      ReportsFilters(
        selectedDate: now,
        startOfWeek: _startOfWeek(now),
        endOfWeek: _endOfWeek(now),
        year: now.year,
        month: now.month,
      ),
    );
  }

  DateTime _startOfWeek(DateTime date) {
    final local = DateTime(date.year, date.month, date.day);
    return local.subtract(Duration(days: local.weekday - 1));
  }

  DateTime _endOfWeek(DateTime date) {
    final start = _startOfWeek(date);
    return start.add(const Duration(days: 6));
  }

  DateTime startOfMonth(int year, int month) => DateTime(year, month, 1);
  DateTime endOfMonth(int year, int month) => DateTime(year, month + 1, 0);
}

final reportsFiltersControllerProvider =
    StateNotifierProvider.autoDispose<
      ReportsController,
      AsyncValue<ReportsFilters>
    >((ref) => ReportsController());

final dailyReportProvider = FutureProvider.autoDispose
    .family<RangeReport, DateTime>((ref, date) async {
      final repo = ref.watch(reportRepositoryProvider);
      return repo.getRangeReport(startDate: date, endDate: date);
    });

final weeklyReportProvider = FutureProvider.autoDispose
    .family<RangeReport, (DateTime, DateTime)>((ref, range) async {
      final repo = ref.watch(reportRepositoryProvider);
      return repo.getRangeReport(startDate: range.$1, endDate: range.$2);
    });

final monthlyReportProvider = FutureProvider.autoDispose
    .family<RangeReport, (int, int)>((ref, ym) async {
      final year = ym.$1;
      final month = ym.$2;
      final controller = ReportsController();
      final start = controller.startOfMonth(year, month);
      final end = controller.endOfMonth(year, month);
      final repo = ref.watch(reportRepositoryProvider);
      return repo.getRangeReport(startDate: start, endDate: end);
    });

final allBikeStatisticsProvider =
    FutureProvider.autoDispose<List<BikeStatistic>>((ref) async {
      final repo = ref.watch(reportRepositoryProvider);
      return repo.getAllBikeStatistics();
    });

import '../entities/rental_entity.dart';

/// Aggregated statistics derived from completed rentals.
class RentalHistoryStats {
  const RentalHistoryStats({
    required this.completedRentals,
    required this.totalIncome,
    required this.averageDurationMinutes,
  });

  final int completedRentals;
  final double totalIncome;
  final int averageDurationMinutes;
}

/// Per-day bucket of income and rentals.
class DailyIncomeEntry {
  const DailyIncomeEntry({
    required this.date,
    required this.income,
    required this.completedRentals,
  });

  final DateTime date;
  final double income;
  final int completedRentals;
}

/// Aggregate statistics for a single bike.
class BikeStatistic {
  const BikeStatistic({
    required this.bikeId,
    required this.bikeBusinessId,
    required this.totalRentals,
    required this.totalMinutes,
    required this.totalRevenue,
    required this.currentStatus,
  });

  final int bikeId;
  final String bikeBusinessId;
  final int totalRentals;
  final int totalMinutes;
  final double totalRevenue;
  final String currentStatus;
}

/// Full report for a given date range.
class RangeReport {
  const RangeReport({
    required this.income,
    required this.completedRentals,
    required this.activeRentals,
    required this.averageDurationMinutes,
    required this.averageDailyIncome,
    required this.mostUsedBikeLabel,
    required this.dailyIncome,
    required this.topBikes,
    required this.availableBikes,
    required this.maintenanceBikes,
  });

  final double income;
  final int completedRentals;
  final int activeRentals;
  final int averageDurationMinutes;
  final double averageDailyIncome;
  final String? mostUsedBikeLabel;
  final List<DailyIncomeEntry> dailyIncome;
  final List<BikeStatistic> topBikes;
  final int availableBikes;
  final int maintenanceBikes;
}

/// Repository contract for rental lifecycle persistence operations.
abstract class RentalRepository {
  Future<List<RentalEntity>> getAllRentals();

  Future<List<RentalEntity>> getActiveRentals();

  Future<List<RentalEntity>> getCompletedRentals();

  Future<List<RentalEntity>> getCompletedRentalsInRange({
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<RentalEntity?> getRentalById(int id);

  Future<RentalHistoryStats> getHistoryStats({
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<int> createRental(RentalEntity rental);

  Future<int> updateRental(RentalEntity rental);

  Future<void> deleteRental(int id);
}

import '../../../bikes/domain/repositories/bike_repository.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';

/// Daily, weekly, monthly, and per-bike report aggregates.
///
/// This repository composes [RentalRepository] and [BikeRepository] data
/// to produce read-only report models. Reports are intentionally pure
/// calculations on top of the existing data so future PDF/Excel/Cloud
/// export features can reuse the exact same numbers.
abstract class ReportRepository {
  /// Build a report covering the inclusive range [startDate..endDate].
  Future<RangeReport> getRangeReport({
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Lifetime statistics for every bike, sorted by totalRevenue desc.
  Future<List<BikeStatistic>> getAllBikeStatistics();
}

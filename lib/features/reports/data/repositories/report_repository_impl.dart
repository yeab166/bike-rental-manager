import '../../../bikes/domain/entities/bike_entity.dart';
import '../../../bikes/domain/repositories/bike_repository.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';
import '../../domain/repositories/report_repository.dart';

/// Composition-based report repository.
///
/// Aggregates data from [RentalRepository] and [BikeRepository] to build
/// read-only report models. All math is performed in Dart for simplicity
/// and portability (matches the repository layer pattern).
class ReportRepositoryImpl implements ReportRepository {
  ReportRepositoryImpl({
    required this._rentalRepository,
    required this._bikeRepository,
  });

  final RentalRepository _rentalRepository;
  final BikeRepository _bikeRepository;

  @override
  Future<RangeReport> getRangeReport({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final completed = await _rentalRepository.getCompletedRentalsInRange(
      startDate: startDate,
      endDate: endDate,
    );
    final active = await _rentalRepository.getActiveRentals();
    final allBikes = await _bikeRepository.getAllBikes();

    final availableBikes = allBikes
        .where((b) => b.availabilityStatus == 'AVAILABLE')
        .length;
    final maintenanceBikes = allBikes
        .where((b) => b.availabilityStatus == 'MAINTENANCE')
        .length;

    final dayStart = DateTime(startDate.year, startDate.month, startDate.day);
    final dayEnd = DateTime(endDate.year, endDate.month, endDate.day);
    final totalDays = dayEnd.difference(dayStart).inDays + 1;

    final income = completed.isEmpty
        ? 0.0
        : completed.fold<double>(0, (s, r) => s + r.totalAmount);
    final totalMinutes = completed.isEmpty
        ? 0
        : completed.fold<int>(0, (s, r) => s + r.durationMinutes);
    final averageDurationMinutes = completed.isEmpty
        ? 0
        : (totalMinutes / completed.length).round();
    final averageDailyIncome = totalDays <= 0 ? 0.0 : income / totalDays;

    // Daily income buckets.
    final dailyIncomeMap = <DateTime, DailyIncomeEntry>{};
    for (final rental in completed) {
      if (rental.endTime == null) continue;
      final local = rental.endTime!.toLocal();
      final dayBucket = DateTime(local.year, local.month, local.day);
      final existing =
          dailyIncomeMap[dayBucket] ??
          DailyIncomeEntry(date: dayBucket, income: 0, completedRentals: 0);
      dailyIncomeMap[dayBucket] = DailyIncomeEntry(
        date: dayBucket,
        income: existing.income + rental.totalAmount,
        completedRentals: existing.completedRentals + 1,
      );
    }
    final dailyIncome = dailyIncomeMap.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    // Per-bike aggregates (for top bikes and most used).
    final bikeAgg = <int, _BikeAgg>{};
    final bikeMap = <int, BikeEntity>{for (final b in allBikes) b.id!: b};
    for (final r in completed) {
      bikeAgg.putIfAbsent(
        r.bikeId,
        () => _BikeAgg(bikeId: r.bikeId, count: 0, revenue: 0),
      );
      final agg = bikeAgg[r.bikeId]!;
      bikeAgg[r.bikeId] = _BikeAgg(
        bikeId: agg.bikeId,
        count: agg.count + 1,
        revenue: agg.revenue + r.totalAmount,
      );
    }

    final mostUsedAggList = bikeAgg.values.toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    final mostUsedBikeLabel = mostUsedAggList.isEmpty
        ? null
        : bikeMap[mostUsedAggList.first.bikeId]?.bikeId ??
              mostUsedAggList.first.bikeId.toString();

    final topBikesAgg = bikeAgg.values.toList()
      ..sort((a, b) => b.revenue.compareTo(a.revenue));
    final topBikes = topBikesAgg.take(5).map((agg) {
      final bike = bikeMap[agg.bikeId];
      return BikeStatistic(
        bikeId: agg.bikeId,
        bikeBusinessId: bike?.bikeId ?? agg.bikeId.toString(),
        totalRentals: agg.count,
        totalMinutes: 0,
        totalRevenue: agg.revenue,
        currentStatus: bike?.availabilityStatus ?? 'UNKNOWN',
      );
    }).toList();

    return RangeReport(
      income: income,
      completedRentals: completed.length,
      activeRentals: active.length,
      averageDurationMinutes: averageDurationMinutes,
      averageDailyIncome: averageDailyIncome,
      mostUsedBikeLabel: mostUsedBikeLabel,
      dailyIncome: dailyIncome,
      topBikes: topBikes,
      availableBikes: availableBikes,
      maintenanceBikes: maintenanceBikes,
    );
  }

  @override
  Future<List<BikeStatistic>> getAllBikeStatistics() async {
    final rentals = await _rentalRepository.getAllRentals();
    final allBikes = await _bikeRepository.getAllBikes();
    final bikeMap = <int, BikeEntity>{for (final b in allBikes) b.id!: b};

    final aggMap = <int, _BikeAgg>{};
    for (final r in rentals) {
      aggMap.putIfAbsent(
        r.bikeId,
        () => _BikeAgg(bikeId: r.bikeId, count: 0, revenue: 0, minutes: 0),
      );
      final agg = aggMap[r.bikeId]!;
      final includeRevenue = r.status == 'COMPLETED';
      aggMap[r.bikeId] = _BikeAgg(
        bikeId: agg.bikeId,
        count: agg.count + 1,
        revenue: agg.revenue + (includeRevenue ? r.totalAmount : 0),
        minutes: agg.minutes + r.durationMinutes,
      );
    }

    // Ensure bikes with no rentals still appear.
    for (final b in allBikes) {
      final id = b.id!;
      if (!aggMap.containsKey(id)) {
        aggMap[id] = _BikeAgg(bikeId: id, count: 0, revenue: 0, minutes: 0);
      }
    }

    final stats = aggMap.values.map((agg) {
      final bike = bikeMap[agg.bikeId];
      return BikeStatistic(
        bikeId: agg.bikeId,
        bikeBusinessId: bike?.bikeId ?? agg.bikeId.toString(),
        totalRentals: agg.count,
        totalMinutes: agg.minutes,
        totalRevenue: agg.revenue,
        currentStatus: bike?.availabilityStatus ?? 'UNKNOWN',
      );
    }).toList();

    stats.sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));
    return stats;
  }
}

class _BikeAgg {
  _BikeAgg({
    required this.bikeId,
    required this.count,
    required this.revenue,
    this.minutes = 0,
  });

  final int bikeId;
  final int count;
  final double revenue;
  final int minutes;
}

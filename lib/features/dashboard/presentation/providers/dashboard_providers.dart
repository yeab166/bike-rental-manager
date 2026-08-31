import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../bikes/data/repositories/bike_repository_impl.dart';
import '../../../bikes/domain/entities/bike_entity.dart';
import '../../../bikes/domain/repositories/bike_repository.dart';
import '../../../business_setup/data/repositories/settings_repository_impl.dart';
import '../../../business_setup/domain/entities/settings_entity.dart';
import '../../../business_setup/domain/repositories/settings_repository.dart';
import '../../../rentals/data/repositories/rental_repository_impl.dart';
import '../../../rentals/domain/entities/rental_entity.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';

final settingsRepositoryProviderForDashboard = Provider<SettingsRepository>((
  ref,
) {
  return SettingsRepositoryImpl();
});

final bikeRepositoryProviderForDashboard = Provider<BikeRepository>((ref) {
  return BikeRepositoryImpl();
});

final rentalRepositoryProviderForDashboard = Provider<RentalRepository>((ref) {
  return RentalRepositoryImpl();
});

class DashboardState {
  const DashboardState({
    this.settings,
    this.bikes = const [],
    this.activeRentals = const [],
    this.todayIncome = 0,
    this.totalBikes = 0,
    this.availableBikes = 0,
    this.activeRentalsCount = 0,
    this.completedRentalsToday = 0,
    this.averageRentalDurationMinutes = 0,
    this.mostUsedBikeLabel = 'N/A',
    this.isLoading = false,
    this.isRefreshing = false,
    this.errorMessage,
  });

  final SettingsEntity? settings;
  final List<BikeEntity> bikes;
  final List<RentalEntity> activeRentals;
  final double todayIncome;
  final int totalBikes;
  final int availableBikes;
  final int activeRentalsCount;
  final int completedRentalsToday;
  final int averageRentalDurationMinutes;
  final String mostUsedBikeLabel;
  final bool isLoading;
  final bool isRefreshing;
  final String? errorMessage;

  DashboardState copyWith({
    SettingsEntity? settings,
    List<BikeEntity>? bikes,
    List<RentalEntity>? activeRentals,
    double? todayIncome,
    int? totalBikes,
    int? availableBikes,
    int? activeRentalsCount,
    int? completedRentalsToday,
    int? averageRentalDurationMinutes,
    String? mostUsedBikeLabel,
    bool? isLoading,
    bool? isRefreshing,
    String? errorMessage,
  }) {
    return DashboardState(
      settings: settings ?? this.settings,
      bikes: bikes ?? this.bikes,
      activeRentals: activeRentals ?? this.activeRentals,
      todayIncome: todayIncome ?? this.todayIncome,
      totalBikes: totalBikes ?? this.totalBikes,
      availableBikes: availableBikes ?? this.availableBikes,
      activeRentalsCount: activeRentalsCount ?? this.activeRentalsCount,
      completedRentalsToday:
          completedRentalsToday ?? this.completedRentalsToday,
      averageRentalDurationMinutes:
          averageRentalDurationMinutes ?? this.averageRentalDurationMinutes,
      mostUsedBikeLabel: mostUsedBikeLabel ?? this.mostUsedBikeLabel,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      errorMessage: errorMessage,
    );
  }

  Map<int, String> get bikeIdLookup {
    final lookup = <int, String>{};
    for (final bike in bikes) {
      if (bike.id != null) {
        lookup[bike.id!] = bike.bikeId;
      }
    }
    return lookup;
  }
}

class DashboardController extends StateNotifier<DashboardState> {
  DashboardController({
    required this.settingsRepository,
    required this.bikeRepository,
    required this.rentalRepository,
  }) : super(const DashboardState());

  final SettingsRepository settingsRepository;
  final BikeRepository bikeRepository;
  final RentalRepository rentalRepository;

  Future<void> loadDashboardData({bool refresh = false}) async {
    state = state.copyWith(
      isLoading: !refresh,
      isRefreshing: refresh,
      errorMessage: null,
    );

    try {
      final settings = await settingsRepository.getSettings();
      final bikes = await bikeRepository.getAllBikes();
      final rentals = await rentalRepository.getAllRentals();

      final activeRentals =
          rentals.where((item) => item.status == 'ACTIVE').toList()
            ..sort((a, b) => b.startTime.compareTo(a.startTime));
      final completedRentals = rentals
          .where((item) => item.status == 'COMPLETED')
          .toList();

      final today = DateTime.now().toLocal();
      final completedToday = completedRentals.where((item) {
        final endTime = item.endTime?.toLocal();
        if (endTime == null) {
          return false;
        }
        return endTime.year == today.year &&
            endTime.month == today.month &&
            endTime.day == today.day;
      }).toList();

      final todayIncome = completedToday.fold<double>(
        0,
        (sum, item) => sum + item.totalAmount,
      );
      final averageDurationMinutes = completedToday.isEmpty
          ? 0
          : (completedToday
                        .map((item) => item.durationMinutes)
                        .reduce((sum, value) => sum + value) /
                    completedToday.length)
                .round();

      var mostUsedBikeLabel = 'N/A';
      if (completedToday.isNotEmpty) {
        final bikeUsage = <int, int>{};
        for (final rental in completedToday) {
          final count = bikeUsage[rental.bikeId] ?? 0;
          bikeUsage[rental.bikeId] = count + 1;
        }

        final mostUsedBikeId = bikeUsage.entries.reduce((current, next) {
          if (next.value > current.value) {
            return next;
          }
          return current;
        }).key;

        final matchingBike = _findBikeById(bikes, mostUsedBikeId);
        mostUsedBikeLabel = matchingBike?.bikeId ?? 'N/A';
      }

      state = state.copyWith(
        settings: settings,
        bikes: bikes,
        activeRentals: activeRentals,
        todayIncome: todayIncome,
        totalBikes: bikes.length,
        availableBikes: bikes
            .where((item) => item.availabilityStatus == 'AVAILABLE')
            .length,
        activeRentalsCount: activeRentals.length,
        completedRentalsToday: completedToday.length,
        averageRentalDurationMinutes: averageDurationMinutes,
        mostUsedBikeLabel: mostUsedBikeLabel,
        isLoading: false,
        isRefreshing: false,
        errorMessage: null,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage:
            'Unable to load dashboard data right now. Please try again.',
      );
    }
  }

  BikeEntity? _findBikeById(List<BikeEntity> bikes, int bikeId) {
    for (final bike in bikes) {
      if (bike.id == bikeId) {
        return bike;
      }
    }
    return null;
  }
}

final dashboardControllerProvider =
    StateNotifierProvider.autoDispose<DashboardController, DashboardState>((
      ref,
    ) {
      final settingsRepository = ref.watch(
        settingsRepositoryProviderForDashboard,
      );
      final bikeRepository = ref.watch(bikeRepositoryProviderForDashboard);
      final rentalRepository = ref.watch(rentalRepositoryProviderForDashboard);

      return DashboardController(
        settingsRepository: settingsRepository,
        bikeRepository: bikeRepository,
        rentalRepository: rentalRepository,
      );
    });

String formatGreeting(DateTime dateTime) {
  final hour = dateTime.hour;
  if (hour < 12) {
    return 'Good Morning';
  }
  if (hour < 18) {
    return 'Good Afternoon';
  }
  return 'Good Evening';
}

String formatCurrency(double value, SettingsEntity? settings) {
  final currencySymbol = settings?.currency ?? 'ETB';
  return NumberFormat.currency(
    symbol: currencySymbol,
    decimalDigits: 2,
  ).format(value);
}

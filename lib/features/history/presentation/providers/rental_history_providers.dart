import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bikes/data/repositories/bike_repository_impl.dart';
import '../../../bikes/domain/entities/bike_entity.dart';
import '../../../bikes/domain/repositories/bike_repository.dart';
import '../../../business_setup/data/repositories/settings_repository_impl.dart';
import '../../../business_setup/domain/entities/settings_entity.dart';
import '../../../business_setup/domain/repositories/settings_repository.dart';
import '../../../rentals/data/repositories/rental_repository_impl.dart';
import '../../../rentals/domain/entities/rental_entity.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';

enum DateFilterPreset { all, today, yesterday, last7Days, thisMonth, custom }

final settingsRepositoryProviderForHistory = Provider<SettingsRepository>((
  ref,
) {
  return SettingsRepositoryImpl();
});

final settingsForHistoryProvider = FutureProvider<SettingsEntity?>((ref) async {
  final repo = ref.watch(settingsRepositoryProviderForHistory);
  return repo.getSettings();
});

final bikeRepositoryForHistory = Provider<BikeRepository>((ref) {
  return BikeRepositoryImpl();
});

final rentalRepositoryProviderForHistory = Provider<RentalRepository>((ref) {
  return RentalRepositoryImpl();
});

class RentalHistoryState {
  const RentalHistoryState({
    this.settings,
    this.bikes = const [],
    this.rentals = const [],
    this.stats = const RentalHistoryStats(
      completedRentals: 0,
      totalIncome: 0,
      averageDurationMinutes: 0,
    ),
    this.searchTerm = '',
    this.dateFilterPreset = DateFilterPreset.all,
    this.customStartDate,
    this.customEndDate,
    this.isLoading = false,
    this.isRefreshing = false,
    this.errorMessage,
  });

  final SettingsEntity? settings;
  final List<BikeEntity> bikes;
  final List<RentalEntity> rentals;
  final RentalHistoryStats stats;
  final String searchTerm;
  final DateFilterPreset dateFilterPreset;
  final DateTime? customStartDate;
  final DateTime? customEndDate;
  final bool isLoading;
  final bool isRefreshing;
  final String? errorMessage;

  RentalHistoryState copyWith({
    SettingsEntity? settings,
    List<BikeEntity>? bikes,
    List<RentalEntity>? rentals,
    RentalHistoryStats? stats,
    String? searchTerm,
    DateFilterPreset? dateFilterPreset,
    DateTime? customStartDate,
    DateTime? customEndDate,
    bool? isLoading,
    bool? isRefreshing,
    String? errorMessage,
    bool clearCustomStart = false,
    bool clearCustomEnd = false,
  }) {
    return RentalHistoryState(
      settings: settings ?? this.settings,
      bikes: bikes ?? this.bikes,
      rentals: rentals ?? this.rentals,
      stats: stats ?? this.stats,
      searchTerm: searchTerm ?? this.searchTerm,
      dateFilterPreset: dateFilterPreset ?? this.dateFilterPreset,
      customStartDate: clearCustomStart
          ? null
          : customStartDate ?? this.customStartDate,
      customEndDate: clearCustomEnd
          ? null
          : customEndDate ?? this.customEndDate,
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

  (DateTime? start, DateTime? end) get resolvedDateRange {
    final now = DateTime.now();
    switch (dateFilterPreset) {
      case DateFilterPreset.all:
        return (null, null);
      case DateFilterPreset.today:
        final day = DateTime(now.year, now.month, now.day);
        return (day, day);
      case DateFilterPreset.yesterday:
        final day = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(const Duration(days: 1));
        return (day, day);
      case DateFilterPreset.last7Days:
        final end = DateTime(now.year, now.month, now.day);
        final start = end.subtract(const Duration(days: 6));
        return (start, end);
      case DateFilterPreset.thisMonth:
        final start = DateTime(now.year, now.month, 1);
        final end = DateTime(now.year, now.month, now.day);
        return (start, end);
      case DateFilterPreset.custom:
        return (customStartDate, customEndDate);
    }
  }

  List<RentalEntity> get filteredRentals {
    final term = searchTerm.trim().toLowerCase();
    if (term.isEmpty) return rentals;

    final lookup = bikeIdLookup;
    return rentals.where((rental) {
      final bikeId = lookup[rental.bikeId] ?? rental.bikeId.toString();
      final customer = rental.customerName.toLowerCase();
      return bikeId.toLowerCase().contains(term) || customer.contains(term);
    }).toList();
  }
}

class RentalHistoryController extends StateNotifier<RentalHistoryState> {
  RentalHistoryController({
    required this.settingsRepository,
    required this.bikeRepository,
    required this.rentalRepository,
  }) : super(const RentalHistoryState());

  final SettingsRepository settingsRepository;
  final BikeRepository bikeRepository;
  final RentalRepository rentalRepository;

  Future<void> loadHistory({bool refresh = false}) async {
    state = state.copyWith(
      isLoading: !refresh,
      isRefreshing: refresh,
      errorMessage: null,
    );

    try {
      final settings = await settingsRepository.getSettings();
      final bikes = await bikeRepository.getAllBikes();
      final (start, end) = state.resolvedDateRange;

      final rentals = await rentalRepository.getCompletedRentalsInRange(
        startDate: start,
        endDate: end,
      );
      final stats = await rentalRepository.getHistoryStats(
        startDate: start,
        endDate: end,
      );

      state = state.copyWith(
        settings: settings,
        bikes: bikes,
        rentals: rentals,
        stats: stats,
        isLoading: false,
        isRefreshing: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage:
            'Unable to load rental history right now. Please try again.',
      );
    }
  }

  void updateSearch(String term) {
    state = state.copyWith(searchTerm: term.trimLeft());
  }

  Future<void> setDateFilter(DateFilterPreset preset) async {
    state = state.copyWith(
      dateFilterPreset: preset,
      clearCustomStart: preset != DateFilterPreset.custom,
      clearCustomEnd: preset != DateFilterPreset.custom,
    );
    await loadHistory();
  }

  Future<void> setCustomRange(DateTime? start, DateTime? end) async {
    state = state.copyWith(
      dateFilterPreset: DateFilterPreset.custom,
      customStartDate: start,
      customEndDate: end,
    );
    await loadHistory();
  }

  Future<void> clearFilters() async {
    state = state.copyWith(
      dateFilterPreset: DateFilterPreset.all,
      clearCustomStart: true,
      clearCustomEnd: true,
      searchTerm: '',
    );
    await loadHistory();
  }
}

final rentalHistoryControllerProvider =
    StateNotifierProvider.autoDispose<
      RentalHistoryController,
      RentalHistoryState
    >((ref) {
      final settingsRepo = ref.watch(settingsRepositoryProviderForHistory);
      final bikeRepo = ref.watch(bikeRepositoryForHistory);
      final rentalRepo = ref.watch(rentalRepositoryProviderForHistory);

      return RentalHistoryController(
        settingsRepository: settingsRepo,
        bikeRepository: bikeRepo,
        rentalRepository: rentalRepo,
      );
    });

final rentalDetailByIdProvider = FutureProvider.autoDispose
    .family<RentalEntity?, int>((ref, id) {
      final repo = ref.watch(rentalRepositoryProviderForHistory);
      return repo.getRentalById(id);
    });

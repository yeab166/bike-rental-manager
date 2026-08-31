import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../business_setup/data/repositories/settings_repository_impl.dart';
import '../../../business_setup/domain/entities/settings_entity.dart';
import '../../../business_setup/domain/repositories/settings_repository.dart';
import '../../../bikes/data/repositories/bike_repository_impl.dart';
import '../../../bikes/domain/entities/bike_entity.dart';
import '../../../bikes/domain/repositories/bike_repository.dart';
import '../../data/repositories/rental_repository_impl.dart';
import '../../domain/entities/rental_entity.dart';
import '../../domain/repositories/rental_repository.dart';

final settingsRepositoryProviderForRentals = Provider<SettingsRepository>((
  ref,
) {
  return SettingsRepositoryImpl();
});

final bikeRepositoryProviderForRentals = Provider<BikeRepository>((ref) {
  return BikeRepositoryImpl();
});

final rentalRepositoryProviderForRentals = Provider<RentalRepository>((ref) {
  return RentalRepositoryImpl();
});

class RentalManagementState {
  const RentalManagementState({
    this.activeRentals = const [],
    this.availableBikes = const [],
    this.allBikes = const [],
    this.settings,
    this.searchTerm = '',
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  });

  final List<RentalEntity> activeRentals;
  final List<BikeEntity> availableBikes;
  final List<BikeEntity> allBikes;
  final SettingsEntity? settings;
  final String searchTerm;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;

  RentalManagementState copyWith({
    List<RentalEntity>? activeRentals,
    List<BikeEntity>? availableBikes,
    List<BikeEntity>? allBikes,
    SettingsEntity? settings,
    String? searchTerm,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    String? successMessage,
  }) {
    return RentalManagementState(
      activeRentals: activeRentals ?? this.activeRentals,
      availableBikes: availableBikes ?? this.availableBikes,
      allBikes: allBikes ?? this.allBikes,
      settings: settings ?? this.settings,
      searchTerm: searchTerm ?? this.searchTerm,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  Map<int, String> get bikeIdLookup {
    final lookup = <int, String>{};
    for (final bike in allBikes) {
      if (bike.id != null) {
        lookup[bike.id!] = bike.bikeId;
      }
    }
    return lookup;
  }

  List<RentalEntity> get filteredActiveRentals {
    if (searchTerm.trim().isEmpty) {
      return activeRentals;
    }

    final term = searchTerm.trim().toLowerCase();
    return activeRentals.where((rental) {
      final bikeId = bikeIdLookup[rental.bikeId] ?? rental.bikeId.toString();
      return bikeId.toLowerCase().contains(term);
    }).toList();
  }
}

class RentalManagementController extends StateNotifier<RentalManagementState> {
  RentalManagementController({
    required this.settingsRepository,
    required this.bikeRepository,
    required this.rentalRepository,
  }) : super(const RentalManagementState());

  final SettingsRepository settingsRepository;
  final BikeRepository bikeRepository;
  final RentalRepository rentalRepository;

  Future<void> loadRentalData() async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final settings = await settingsRepository.getSettings();
      final bikes = await bikeRepository.getAllBikes();
      final activeRentals = await rentalRepository.getActiveRentals();

      state = state.copyWith(
        isLoading: false,
        settings: settings,
        allBikes: bikes,
        availableBikes: bikes
            .where((item) => item.availabilityStatus == 'AVAILABLE')
            .toList(),
        activeRentals: activeRentals,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load rental data right now. Please try again.',
      );
    }
  }

  Future<void> search(String query) async {
    state = state.copyWith(searchTerm: query.trimLeft());
  }

  Future<void> startRental({
    required int bikeId,
    required String customerName,
    String? notes,
  }) async {
    final trimmedCustomerName = customerName.trim();
    if (trimmedCustomerName.isEmpty) {
      state = state.copyWith(errorMessage: 'Customer name is required.');
      return;
    }

    final settings = state.settings;
    if (settings == null) {
      state = state.copyWith(
        errorMessage:
            'Business settings are not available yet. Complete Business Setup first.',
      );
      return;
    }

    final bike = state.allBikes.firstWhere(
      (item) => item.id == bikeId,
      orElse: () => BikeEntity(
        bikeId: '',
        availabilityStatus: 'MAINTENANCE',
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    if (bike.id == null || bike.availabilityStatus != 'AVAILABLE') {
      state = state.copyWith(
        errorMessage: 'Only AVAILABLE bikes can be rented.',
      );
      return;
    }

    state = state.copyWith(
      isSubmitting: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final createdAt = DateTime.now().toUtc();
      final rental = RentalEntity(
        bikeId: bike.id!,
        customerName: trimmedCustomerName,
        startTime: createdAt,
        durationMinutes: 0,
        pricePerUnit: settings.defaultPrice,
        totalAmount: 0,
        status: 'ACTIVE',
        notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
        createdAt: createdAt,
        updatedAt: createdAt,
      );

      await rentalRepository.createRental(rental);

      final updatedBike = BikeEntity(
        id: bike.id,
        bikeId: bike.bikeId,
        availabilityStatus: 'RENTED',
        note: bike.note,
        createdAt: bike.createdAt,
        updatedAt: createdAt,
      );
      await bikeRepository.updateBike(updatedBike);

      await loadRentalData();
      state = state.copyWith(
        isSubmitting: false,
        successMessage: 'Rental started successfully.',
      );
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Unable to start rental. Please try again.',
      );
    }
  }

  Future<void> finishRental(int rentalId) async {
    final rental = state.activeRentals.firstWhere(
      (item) => item.id == rentalId,
      orElse: () => RentalEntity(
        bikeId: -1,
        customerName: '',
        startTime: DateTime.now().toUtc(),
        durationMinutes: 0,
        pricePerUnit: 0,
        totalAmount: 0,
        status: 'COMPLETED',
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    if (rental.id == null || rental.status != 'ACTIVE') {
      state = state.copyWith(
        errorMessage: 'Only ACTIVE rentals can be finished.',
      );
      return;
    }

    state = state.copyWith(
      isSubmitting: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final endTime = DateTime.now().toUtc();
      final duration = endTime.difference(rental.startTime);
      final durationMinutes = duration.inMinutes < 0 ? 0 : duration.inMinutes;
      final totalAmount = durationMinutes * rental.pricePerUnit;

      final completedRental = RentalEntity(
        id: rental.id,
        bikeId: rental.bikeId,
        customerName: rental.customerName,
        startTime: rental.startTime,
        endTime: endTime,
        durationMinutes: durationMinutes,
        pricePerUnit: rental.pricePerUnit,
        totalAmount: totalAmount,
        status: 'COMPLETED',
        notes: rental.notes,
        createdAt: rental.createdAt,
        updatedAt: endTime,
      );

      await rentalRepository.updateRental(completedRental);

      final bike = state.allBikes.firstWhere(
        (item) => item.id == rental.bikeId,
        orElse: () => BikeEntity(
          bikeId: '',
          availabilityStatus: 'MAINTENANCE',
          createdAt: DateTime.now().toUtc(),
          updatedAt: DateTime.now().toUtc(),
        ),
      );

      if (bike.id != null) {
        final updatedBike = BikeEntity(
          id: bike.id,
          bikeId: bike.bikeId,
          availabilityStatus: 'AVAILABLE',
          note: bike.note,
          createdAt: bike.createdAt,
          updatedAt: endTime,
        );
        await bikeRepository.updateBike(updatedBike);
      }

      await loadRentalData();
      state = state.copyWith(
        isSubmitting: false,
        successMessage: 'Rental finished successfully.',
      );
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Unable to finish rental. Please try again.',
      );
    }
  }
}

final rentalManagementControllerProvider =
    StateNotifierProvider.autoDispose<
      RentalManagementController,
      RentalManagementState
    >((ref) {
      final settingsRepository = ref.watch(
        settingsRepositoryProviderForRentals,
      );
      final bikeRepository = ref.watch(bikeRepositoryProviderForRentals);
      final rentalRepository = ref.watch(rentalRepositoryProviderForRentals);

      return RentalManagementController(
        settingsRepository: settingsRepository,
        bikeRepository: bikeRepository,
        rentalRepository: rentalRepository,
      );
    });

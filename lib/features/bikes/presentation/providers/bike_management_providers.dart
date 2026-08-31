import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/bike_repository_impl.dart';
import '../../../rentals/data/repositories/rental_repository_impl.dart';
import '../../domain/entities/bike_entity.dart';
import '../../domain/repositories/bike_repository.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';

final bikeRepositoryProvider = Provider<BikeRepository>((ref) {
  return BikeRepositoryImpl();
});

final rentalRepositoryProvider = Provider<RentalRepository>((ref) {
  return RentalRepositoryImpl();
});

class BikeManagementState {
  const BikeManagementState({
    this.bikes = const [],
    this.searchTerm = '',
    this.isLoading = false,
    this.isSubmitting = false,
    this.isBusy = false,
    this.errorMessage,
    this.successMessage,
  });

  final List<BikeEntity> bikes;
  final String searchTerm;
  final bool isLoading;
  final bool isSubmitting;
  final bool isBusy;
  final String? errorMessage;
  final String? successMessage;

  BikeManagementState copyWith({
    List<BikeEntity>? bikes,
    String? searchTerm,
    bool? isLoading,
    bool? isSubmitting,
    bool? isBusy,
    String? errorMessage,
    String? successMessage,
  }) {
    return BikeManagementState(
      bikes: bikes ?? this.bikes,
      searchTerm: searchTerm ?? this.searchTerm,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  List<BikeEntity> get filteredBikes {
    if (searchTerm.trim().isEmpty) {
      return bikes;
    }

    final term = searchTerm.trim().toLowerCase();
    return bikes
        .where((bike) => bike.bikeId.toLowerCase().contains(term))
        .toList();
  }
}

class BikeManagementController extends StateNotifier<BikeManagementState> {
  BikeManagementController({
    required this.bikeRepository,
    required this.rentalRepository,
  }) : super(const BikeManagementState());

  final BikeRepository bikeRepository;
  final RentalRepository rentalRepository;

  Future<void> loadBikes() async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final bikes = await bikeRepository.getAllBikes();
      state = state.copyWith(
        isLoading: false,
        isBusy: false,
        bikes: bikes,
        errorMessage: null,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        isBusy: false,
        errorMessage: 'Unable to load bikes right now. Please try again.',
      );
    }
  }

  Future<void> search(String query) async {
    state = state.copyWith(searchTerm: query.trimLeft());
  }

  Future<void> createBike(BikeEntity bike) async {
    final trimmedBikeId = bike.bikeId.trim();
    if (trimmedBikeId.isEmpty) {
      state = state.copyWith(errorMessage: 'Bike ID is required.');
      return;
    }

    if (bike.bikeId != trimmedBikeId) {
      state = state.copyWith(
        errorMessage: 'Bike ID cannot start or end with spaces.',
      );
      return;
    }

    state = state.copyWith(
      isSubmitting: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final existingBike = await bikeRepository.getBikeByBikeId(trimmedBikeId);
      if (existingBike != null) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage:
              'Bike ID "$trimmedBikeId" already exists. Please choose another one.',
        );
        return;
      }

      final timestamp = DateTime.now().toUtc();
      final newBike = BikeEntity(
        bikeId: trimmedBikeId,
        availabilityStatus: bike.availabilityStatus,
        note: bike.note?.trim().isEmpty == true ? null : bike.note?.trim(),
        createdAt: timestamp,
        updatedAt: timestamp,
      );

      await bikeRepository.createBike(newBike);
      await loadBikes();
      state = state.copyWith(
        isSubmitting: false,
        successMessage: 'Bike created successfully.',
      );
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Unable to create bike. Please try again.',
      );
    }
  }

  Future<void> updateBike(BikeEntity bike) async {
    final trimmedBikeId = bike.bikeId.trim();

    if (trimmedBikeId.isEmpty) {
      state = state.copyWith(errorMessage: 'Bike ID is required.');
      return;
    }

    if (bike.bikeId != trimmedBikeId) {
      state = state.copyWith(
        errorMessage: 'Bike ID cannot start or end with spaces.',
      );
      return;
    }

    final existingBike = await bikeRepository.getBikeByBikeId(trimmedBikeId);
    if (existingBike != null && existingBike.id != bike.id) {
      state = state.copyWith(
        errorMessage:
            'Bike ID "$trimmedBikeId" already exists. Please choose another one.',
      );
      return;
    }

    state = state.copyWith(
      isSubmitting: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final activeRentals = await rentalRepository.getActiveRentals();
      final hasActiveRental = activeRentals.any(
        (rental) => rental.bikeId == bike.id,
      );

      if (bike.availabilityStatus == 'AVAILABLE' && hasActiveRental) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage:
              'This bike cannot be marked AVAILABLE while an active rental is still open.',
        );
        return;
      }

      final timestamp = DateTime.now().toUtc();
      final updatedBike = BikeEntity(
        id: bike.id,
        bikeId: trimmedBikeId,
        availabilityStatus: bike.availabilityStatus,
        note: bike.note?.trim().isEmpty == true ? null : bike.note?.trim(),
        createdAt: bike.createdAt,
        updatedAt: timestamp,
      );

      await bikeRepository.updateBike(updatedBike);
      await loadBikes();
      state = state.copyWith(
        isSubmitting: false,
        successMessage: 'Bike updated successfully.',
      );
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Unable to update bike. Please try again.',
      );
    }
  }

  Future<void> deleteBike(int id) async {
    state = state.copyWith(
      isSubmitting: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final activeRentals = await rentalRepository.getActiveRentals();
      final hasActiveRental = activeRentals.any(
        (rental) => rental.bikeId == id,
      );

      if (hasActiveRental) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: 'A bike with an active rental cannot be deleted.',
        );
        return;
      }

      await bikeRepository.deleteBike(id);
      final updatedBikes = state.bikes.where((item) => item.id != id).toList();
      state = state.copyWith(
        isSubmitting: false,
        bikes: updatedBikes,
        successMessage: 'Bike deleted successfully.',
      );
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Unable to delete bike. Please try again.',
      );
    }
  }
}

final bikeManagementControllerProvider =
    StateNotifierProvider.autoDispose<
      BikeManagementController,
      BikeManagementState
    >((ref) {
      final bikeRepository = ref.watch(bikeRepositoryProvider);
      final rentalRepository = ref.watch(rentalRepositoryProvider);
      return BikeManagementController(
        bikeRepository: bikeRepository,
        rentalRepository: rentalRepository,
      );
    });

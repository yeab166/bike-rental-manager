import '../entities/bike_entity.dart';

/// Repository contract for bike inventory persistence operations.
abstract class BikeRepository {
  Future<List<BikeEntity>> getAllBikes();

  Future<BikeEntity?> getBikeById(int id);

  Future<BikeEntity?> getBikeByBikeId(String bikeId);

  Future<int> createBike(BikeEntity bike);

  Future<int> updateBike(BikeEntity bike);

  Future<void> deleteBike(int id);
}

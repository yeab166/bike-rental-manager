import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:bike_rental_manager/core/database/app_database.dart';
import 'package:bike_rental_manager/core/database/database_constants.dart';
import 'package:bike_rental_manager/core/models/export/export_data.dart';
import 'package:bike_rental_manager/core/services/backup_service.dart';
import 'package:bike_rental_manager/core/services/backup_validation_service.dart';
import 'package:bike_rental_manager/core/services/excel_export_service.dart';
import 'package:bike_rental_manager/core/services/file_service.dart';
import 'package:bike_rental_manager/core/services/pdf_export_service.dart';
import 'package:bike_rental_manager/core/services/restore_service.dart';
import 'package:bike_rental_manager/features/bikes/data/repositories/bike_repository_impl.dart';
import 'package:bike_rental_manager/features/bikes/domain/entities/bike_entity.dart';
import 'package:bike_rental_manager/features/business_setup/data/repositories/settings_repository_impl.dart';
import 'package:bike_rental_manager/features/business_setup/domain/entities/settings_entity.dart';
import 'package:bike_rental_manager/features/rentals/data/repositories/rental_repository_impl.dart';
import 'package:bike_rental_manager/features/rentals/domain/entities/rental_entity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async {
            if (call.method == 'getApplicationDocumentsDirectory') {
              return Directory.systemTemp.path;
            }
            return null;
          },
        );
  });

  tearDown(() async {
    await AppDatabase.instance.close();
    SharedPreferences.setMockInitialValues({});
  });

  group('repository integration coverage', () {
    test(
      'persists settings, bikes, and rentals through the SQLite repositories',
      () async {
        await _resetDatabase();

        final settingsRepo = SettingsRepositoryImpl(
          database: AppDatabase.instance,
        );
        final bikeRepo = BikeRepositoryImpl(database: AppDatabase.instance);
        final rentalRepo = RentalRepositoryImpl(database: AppDatabase.instance);

        final createdAt = DateTime.utc(2025, 1, 1, 10, 0, 0);
        final settings = SettingsEntity(
          businessName: 'Lakeview Bikes',
          currency: 'ETB',
          rentalUnit: 'Hour',
          defaultPrice: 150,
          phoneNumber: '0911000000',
          address: 'Addis Ababa',
          createdAt: createdAt,
          updatedAt: createdAt,
        );

        final settingsId = await settingsRepo.saveSettings(settings);
        expect(settingsId, greaterThan(0));

        final persistedSettings = await settingsRepo.getSettings();
        expect(persistedSettings, isNotNull);
        expect(persistedSettings?.businessName, settings.businessName);
        expect(persistedSettings?.currency, settings.currency);
        expect(persistedSettings?.rentalUnit, settings.rentalUnit);
        expect(persistedSettings?.defaultPrice, settings.defaultPrice);
        expect(persistedSettings?.phoneNumber, settings.phoneNumber);
        expect(persistedSettings?.address, settings.address);

        final bike = BikeEntity(
          bikeId: 'BK-100',
          availabilityStatus: 'AVAILABLE',
          note: 'Ready for rental',
          createdAt: createdAt,
          updatedAt: createdAt,
        );

        final bikeId = await bikeRepo.createBike(bike);
        expect(bikeId, greaterThan(0));

        final createdBike = await bikeRepo.getBikeById(bikeId);
        expect(createdBike, isNotNull);
        expect(createdBike?.bikeId, 'BK-100');

        final updatedBike = BikeEntity(
          id: createdBike!.id,
          bikeId: 'BK-100',
          availabilityStatus: 'RENTED',
          note: 'Rented',
          createdAt: createdAt,
          updatedAt: createdAt,
        );
        await bikeRepo.updateBike(updatedBike);
        final afterUpdate = await bikeRepo.getBikeById(bikeId);
        expect(afterUpdate?.availabilityStatus, 'RENTED');

        final rental = RentalEntity(
          bikeId: createdBike.id!,
          customerName: 'Alice',
          startTime: createdAt,
          durationMinutes: 60,
          pricePerUnit: 150,
          totalAmount: 9000,
          status: 'ACTIVE',
          notes: 'daily rental',
          createdAt: createdAt,
          updatedAt: createdAt,
        );

        final rentalId = await rentalRepo.createRental(rental);
        expect(rentalId, greaterThan(0));

        final activeRentals = await rentalRepo.getActiveRentals();
        expect(activeRentals, hasLength(1));
        expect(activeRentals.first.customerName, 'Alice');

        final completedRental = RentalEntity(
          id: rentalId,
          bikeId: createdBike.id!,
          customerName: 'Alice',
          startTime: createdAt,
          endTime: createdAt.add(const Duration(minutes: 120)),
          durationMinutes: 120,
          pricePerUnit: 150,
          totalAmount: 18000,
          status: 'COMPLETED',
          notes: 'daily rental',
          createdAt: createdAt,
          updatedAt: createdAt,
        );

        await rentalRepo.updateRental(completedRental);
        final stats = await rentalRepo.getHistoryStats();
        expect(stats.completedRentals, 1);
        expect(stats.totalIncome, 18000);
        expect(stats.averageDurationMinutes, 120);

        await bikeRepo.deleteBike(createdBike.id!);
        await rentalRepo.deleteRental(rentalId);
        await settingsRepo.deleteSettings();

        expect(await bikeRepo.getBikeById(createdBike.id!), isNull);
        expect(await rentalRepo.getRentalById(rentalId), isNull);
        expect(await settingsRepo.getSettings(), isNull);
      },
    );
  });

  group('backup, restore, and export service coverage', () {
    test(
      'creates backup metadata, validates the backup, and restores safely',
      () async {
        await _resetDatabase();

        final settingsRepo = SettingsRepositoryImpl(
          database: AppDatabase.instance,
        );
        final bikeRepo = BikeRepositoryImpl(database: AppDatabase.instance);
        final rentalRepo = RentalRepositoryImpl(database: AppDatabase.instance);

        final createdAt = DateTime.utc(2025, 1, 3, 12, 0, 0);
        final settings = SettingsEntity(
          businessName: 'Lakeview Bikes',
          currency: 'ETB',
          rentalUnit: 'Hour',
          defaultPrice: 180,
          phoneNumber: '0911111111',
          address: 'Dire Dawa',
          createdAt: createdAt,
          updatedAt: createdAt,
        );
        await settingsRepo.saveSettings(settings);

        final bike = BikeEntity(
          bikeId: 'BK-200',
          availabilityStatus: 'AVAILABLE',
          note: 'Ready to rent',
          createdAt: createdAt,
          updatedAt: createdAt,
        );
        final bikeId = await bikeRepo.createBike(bike);

        await rentalRepo.createRental(
          RentalEntity(
            bikeId: bikeId,
            customerName: 'Bob',
            startTime: createdAt,
            durationMinutes: 30,
            pricePerUnit: 180,
            totalAmount: 5400,
            status: 'ACTIVE',
            createdAt: createdAt,
            updatedAt: createdAt,
          ),
        );

        final testRoot = await Directory.systemTemp.createTemp(
          'bkr_backup_root_',
        );
        SharedPreferences.setMockInitialValues({
          'backup_location_root': testRoot.path,
        });

        final backupService = BackupService();
        final backupResult = await backupService.createBackup();
        expect(backupResult.success, isTrue, reason: backupResult.message);
        expect(backupResult.filePath, isNotNull);

        final backupFile = File(backupResult.filePath!);
        expect(await backupFile.exists(), isTrue);

        final metadataFile = File(
          backupFile.path.replaceAll('.db', '_metadata.json'),
        );
        expect(await metadataFile.exists(), isTrue);

        final validationError = await BackupValidationService.instance
            .validateBackupFile(backupFile.path);
        expect(validationError, isNull);

        await AppDatabase.instance.close();

        final restoreService = RestoreService();
        final restoreResult = await restoreService.restoreFromBackup(
          backupFile.path,
        );
        expect(restoreResult.success, isTrue, reason: restoreResult.message);

        await AppDatabase.instance.database;

        final persisted = await settingsRepo.getSettings();
        expect(persisted?.businessName, 'Lakeview Bikes');

        await testRoot.delete(recursive: true);
      },
    );

    test(
      'generates export files with stable naming and writeable data',
      () async {
        final exportSummary = ExportSummary(
          totalIncome: 1250,
          completedRentals: 2,
          activeRentals: 1,
          averageDuration: 75,
          mostUsedBike: 'BK-200',
        );

        final exportData = ExportData(
          businessName: 'Lakeview Bikes',
          reportType: ReportType.daily,
          generatedDate: DateTime.utc(2025, 2, 5),
          phoneNumber: '0911000000',
          address: 'Addis Ababa',
          summary: exportSummary,
          rentals: [
            ExportRental(
              bikeId: 'BK-200',
              customerName: 'Bob',
              startTime: DateTime.utc(2025, 2, 5, 9),
              endTime: DateTime.utc(2025, 2, 5, 10),
              duration: 60,
              pricePerUnit: 180,
              totalAmount: 180,
              status: 'COMPLETED',
            ),
          ],
          bikeStatistics: [
            ExportBikeStatistic(
              bikeId: 'BK-200',
              totalRentals: 1,
              totalRentalTime: 60,
              revenueGenerated: 180,
              currentStatus: 'AVAILABLE',
            ),
          ],
        );

        final pdfFile = await PdfExportService.instance.generatePdf(exportData);
        final excelFile = await ExcelExportService.instance.generateExcel(
          exportData,
        );

        expect(pdfFile.existsSync(), isTrue);
        expect(excelFile.existsSync(), isTrue);
        expect(pdfFile.path.endsWith('.pdf'), isTrue);
        expect(excelFile.path.endsWith('.xlsx'), isTrue);

        final documentsDirectory = await FileService.instance
            .getApplicationDocumentsDirectory();
        expect(documentsDirectory.existsSync(), isTrue);

        await pdfFile.delete();
        await excelFile.delete();
      },
    );
  });
}

Future<void> _resetDatabase() async {
  await AppDatabase.instance.close();

  final databasesPath = await sqflite.getDatabasesPath();
  final dbFile = File(p.join(databasesPath, DatabaseConstants.databaseName));
  if (await dbFile.exists()) {
    await dbFile.delete();
  }

  await AppDatabase.instance.database;
}

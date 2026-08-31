/// Data models for export functionality.
library;

/// Export data model containing all information needed for PDF and Excel exports.
class ExportData {
  const ExportData({
    required this.businessName,
    required this.reportType,
    required this.generatedDate,
    this.phoneNumber,
    this.address,
    required this.summary,
    required this.rentals,
    required this.bikeStatistics,
  });

  final String businessName;
  final ReportType reportType;
  final DateTime generatedDate;
  final String? phoneNumber;
  final String? address;
  final ExportSummary summary;
  final List<ExportRental> rentals;
  final List<ExportBikeStatistic> bikeStatistics;
}

/// Type of report being exported.
enum ReportType { daily, weekly, monthly, bikeStatistics, rentalHistory }

/// Summary statistics for export.
class ExportSummary {
  const ExportSummary({
    required this.totalIncome,
    required this.completedRentals,
    required this.activeRentals,
    required this.averageDuration,
    this.mostUsedBike,
  });

  final double totalIncome;
  final int completedRentals;
  final int activeRentals;
  final double averageDuration;
  final String? mostUsedBike;
}

/// Rental data for export.
class ExportRental {
  const ExportRental({
    required this.bikeId,
    required this.customerName,
    required this.startTime,
    required this.endTime,
    required this.duration,
    required this.pricePerUnit,
    required this.totalAmount,
    required this.status,
  });

  final String bikeId;
  final String customerName;
  final DateTime startTime;
  final DateTime? endTime;
  final int duration; // in minutes
  final double pricePerUnit;
  final double totalAmount;
  final String status;
}

/// Bike statistics for export.
class ExportBikeStatistic {
  const ExportBikeStatistic({
    required this.bikeId,
    required this.totalRentals,
    required this.totalRentalTime,
    required this.revenueGenerated,
    required this.currentStatus,
  });

  final String bikeId;
  final int totalRentals;
  final int totalRentalTime; // in minutes
  final double revenueGenerated;
  final String currentStatus;
}

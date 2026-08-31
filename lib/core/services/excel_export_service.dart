import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../models/export/export_data.dart';
import 'file_service.dart';

/// Service for generating professional Excel exports.
class ExcelExportService {
  ExcelExportService._();

  static final ExcelExportService instance = ExcelExportService._();

  /// Generates an Excel workbook from export data.
  Future<File> generateExcel(ExportData data) async {
    final excel = Excel.createExcel();

    // Delete default sheet
    excel.delete('Sheet1');

    // Create sheets
    final summarySheet = excel['Summary'];
    final rentalsSheet = excel['Rental History'];
    final bikeStatsSheet = excel['Bike Statistics'];

    // Build Summary sheet
    _buildSummarySheet(summarySheet, data);

    // Build Rental History sheet
    _buildRentalsSheet(rentalsSheet, data);

    // Build Bike Statistics sheet
    _buildBikeStatisticsSheet(bikeStatsSheet, data);

    // Save file
    final bytes = excel.encode();
    if (bytes == null) {
      throw Exception('Failed to encode Excel file');
    }

    final directory = await FileService.instance
        .getApplicationDocumentsDirectory();
    final filename = FileService.instance.generateFilename(
      data.reportType,
      data.generatedDate,
      format: 'xlsx',
    );

    return await FileService.instance.saveFile(
      directory: directory,
      filename: filename,
      bytes: bytes,
    );
  }

  void _buildSummarySheet(Sheet sheet, ExportData data) {
    // Header
    sheet.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'Business Name',
    );
    sheet.cell(CellIndex.indexByString('B1')).value = TextCellValue(
      data.businessName,
    );

    sheet.cell(CellIndex.indexByString('A2')).value = TextCellValue(
      'Report Type',
    );
    sheet.cell(CellIndex.indexByString('B2')).value = TextCellValue(
      _getReportTitle(data.reportType),
    );

    sheet.cell(CellIndex.indexByString('A3')).value = TextCellValue(
      'Generated Date',
    );
    sheet.cell(CellIndex.indexByString('B3')).value = TextCellValue(
      _formatDateTime(data.generatedDate),
    );

    if (data.phoneNumber != null) {
      sheet.cell(CellIndex.indexByString('A4')).value = TextCellValue('Phone');
      sheet.cell(CellIndex.indexByString('B4')).value = TextCellValue(
        data.phoneNumber!,
      );
    }

    if (data.address != null) {
      sheet.cell(CellIndex.indexByString('A5')).value = TextCellValue(
        'Address',
      );
      sheet.cell(CellIndex.indexByString('B5')).value = TextCellValue(
        data.address!,
      );
    }

    // Summary statistics
    final startRow = data.phoneNumber != null
        ? 7
        : (data.address != null ? 7 : 6);

    sheet.cell(CellIndex.indexByString('A$startRow')).value = TextCellValue(
      'Income',
    );
    sheet.cell(CellIndex.indexByString('B$startRow')).value = TextCellValue(
      '\$${data.summary.totalIncome.toStringAsFixed(2)}',
    );

    sheet.cell(CellIndex.indexByString('A${startRow + 1}')).value =
        TextCellValue('Completed Rentals');
    sheet.cell(CellIndex.indexByString('B${startRow + 1}')).value =
        IntCellValue(data.summary.completedRentals);

    sheet.cell(CellIndex.indexByString('A${startRow + 2}')).value =
        TextCellValue('Active Rentals');
    sheet.cell(CellIndex.indexByString('B${startRow + 2}')).value =
        IntCellValue(data.summary.activeRentals);

    sheet.cell(CellIndex.indexByString('A${startRow + 3}')).value =
        TextCellValue('Average Duration');
    sheet.cell(CellIndex.indexByString('B${startRow + 3}')).value =
        TextCellValue('${data.summary.averageDuration.toStringAsFixed(0)} min');

    if (data.summary.mostUsedBike != null) {
      sheet.cell(CellIndex.indexByString('A${startRow + 4}')).value =
          TextCellValue('Most Used Bike');
      sheet.cell(CellIndex.indexByString('B${startRow + 4}')).value =
          TextCellValue(data.summary.mostUsedBike!);
    }
  }

  void _buildRentalsSheet(Sheet sheet, ExportData data) {
    // Headers
    final headers = [
      'Bike ID',
      'Customer Name',
      'Start Time',
      'End Time',
      'Duration',
      'Price Per Unit',
      'Total Amount',
      'Status',
    ];

    for (var i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(rowIndex: 1, columnIndex: i),
      );
      cell.value = TextCellValue(headers[i]);
    }

    // Data rows
    for (var i = 0; i < data.rentals.length; i++) {
      final rental = data.rentals[i];
      final row = i + 2;

      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 0))
          .value = TextCellValue(
        rental.bikeId,
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 1))
          .value = TextCellValue(
        rental.customerName,
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 2))
          .value = TextCellValue(
        _formatDateTime(rental.startTime),
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 3))
          .value = TextCellValue(
        rental.endTime != null ? _formatDateTime(rental.endTime!) : '-',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 4))
          .value = TextCellValue(
        '${rental.duration} min',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 5))
          .value = TextCellValue(
        '\$${rental.pricePerUnit.toStringAsFixed(2)}',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 6))
          .value = TextCellValue(
        '\$${rental.totalAmount.toStringAsFixed(2)}',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 7))
          .value = TextCellValue(
        rental.status,
      );
    }
  }

  void _buildBikeStatisticsSheet(Sheet sheet, ExportData data) {
    // Headers
    final headers = [
      'Bike ID',
      'Total Rentals',
      'Total Rental Time',
      'Revenue Generated',
      'Current Status',
    ];

    for (var i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(rowIndex: 1, columnIndex: i),
      );
      cell.value = TextCellValue(headers[i]);
    }

    // Data rows
    for (var i = 0; i < data.bikeStatistics.length; i++) {
      final stat = data.bikeStatistics[i];
      final row = i + 2;

      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 0))
          .value = TextCellValue(
        stat.bikeId,
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 1))
          .value = IntCellValue(
        stat.totalRentals,
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 2))
          .value = TextCellValue(
        '${stat.totalRentalTime} min',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 3))
          .value = TextCellValue(
        '\$${stat.revenueGenerated.toStringAsFixed(2)}',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: row, columnIndex: 4))
          .value = TextCellValue(
        stat.currentStatus,
      );
    }
  }

  String _getReportTitle(ReportType type) {
    switch (type) {
      case ReportType.daily:
        return 'Daily Report';
      case ReportType.weekly:
        return 'Weekly Report';
      case ReportType.monthly:
        return 'Monthly Report';
      case ReportType.bikeStatistics:
        return 'Bike Statistics';
      case ReportType.rentalHistory:
        return 'Rental History';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final formatter = DateFormat('yyyy-MM-dd HH:mm');
    return formatter.format(dateTime);
  }
}

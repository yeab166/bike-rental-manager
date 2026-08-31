import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/export/export_data.dart';
import 'file_service.dart';

/// Service for generating professional PDF exports.
class PdfExportService {
  PdfExportService._();

  static final PdfExportService instance = PdfExportService._();

  /// Generates a PDF document from export data.
  Future<File> generatePdf(ExportData data) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) => [
          _buildHeader(data),
          pw.SizedBox(height: 24),
          _buildSummary(data),
          pw.SizedBox(height: 24),
          _buildRentalTable(data),
          if (data.bikeStatistics.isNotEmpty) ...[
            pw.SizedBox(height: 24),
            _buildBikeStatisticsTable(data),
          ],
        ],
        footer: (pw.Context context) => _buildFooter(context),
      ),
    );

    final bytes = await pdf.save();
    final directory = await FileService.instance
        .getApplicationDocumentsDirectory();
    final filename = FileService.instance.generateFilename(
      data.reportType,
      data.generatedDate,
      format: 'pdf',
    );

    return await FileService.instance.saveFile(
      directory: directory,
      filename: filename,
      bytes: bytes,
    );
  }

  pw.Widget _buildHeader(ExportData data) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          data.businessName,
          style: pw.TextStyle(
            fontSize: 24,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue900,
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          _getReportTitle(data.reportType),
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Generated: ${_formatDateTime(data.generatedDate)}',
          style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
        ),
        if (data.phoneNumber != null) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            'Phone: ${data.phoneNumber}',
            style: pw.TextStyle(fontSize: 12),
          ),
        ],
        if (data.address != null) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            'Address: ${data.address}',
            style: pw.TextStyle(fontSize: 12),
          ),
        ],
        pw.Divider(thickness: 2, color: PdfColors.blue900),
      ],
    );
  }

  pw.Widget _buildSummary(ExportData data) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.blue50,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Summary',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            children: [
              pw.Expanded(
                child: _buildSummaryItem(
                  'Total Income',
                  '\$${data.summary.totalIncome.toStringAsFixed(2)}',
                ),
              ),
              pw.Expanded(
                child: _buildSummaryItem(
                  'Completed Rentals',
                  data.summary.completedRentals.toString(),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            children: [
              pw.Expanded(
                child: _buildSummaryItem(
                  'Active Rentals',
                  data.summary.activeRentals.toString(),
                ),
              ),
              pw.Expanded(
                child: _buildSummaryItem(
                  'Avg Duration',
                  '${data.summary.averageDuration.toStringAsFixed(0)} min',
                ),
              ),
            ],
          ),
          if (data.summary.mostUsedBike != null) ...[
            pw.SizedBox(height: 12),
            _buildSummaryItem('Most Used Bike', data.summary.mostUsedBike!),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildSummaryItem(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  pw.Widget _buildRentalTable(ExportData data) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Rental History',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          columnWidths: {
            0: const pw.FixedColumnWidth(60),
            1: const pw.FlexColumnWidth(2),
            2: const pw.FlexColumnWidth(1.5),
            3: const pw.FlexColumnWidth(1.5),
            4: const pw.FixedColumnWidth(60),
            5: const pw.FixedColumnWidth(60),
            6: const pw.FixedColumnWidth(60),
            7: const pw.FlexColumnWidth(70),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.blue900),
              children: [
                _buildTableCell('Bike ID', isHeader: true),
                _buildTableCell('Customer', isHeader: true),
                _buildTableCell('Start Time', isHeader: true),
                _buildTableCell('End Time', isHeader: true),
                _buildTableCell('Duration', isHeader: true),
                _buildTableCell('Price/Unit', isHeader: true),
                _buildTableCell('Total', isHeader: true),
                _buildTableCell('Status', isHeader: true),
              ],
            ),
            ...data.rentals.map(
              (rental) => pw.TableRow(
                children: [
                  _buildTableCell(rental.bikeId),
                  _buildTableCell(rental.customerName),
                  _buildTableCell(_formatDateTime(rental.startTime)),
                  _buildTableCell(
                    rental.endTime != null
                        ? _formatDateTime(rental.endTime!)
                        : '-',
                  ),
                  _buildTableCell('${rental.duration} min'),
                  _buildTableCell(
                    '\$${rental.pricePerUnit.toStringAsFixed(2)}',
                  ),
                  _buildTableCell('\$${rental.totalAmount.toStringAsFixed(2)}'),
                  _buildTableCell(rental.status),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildBikeStatisticsTable(ExportData data) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Bike Statistics',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          columnWidths: {
            0: const pw.FixedColumnWidth(60),
            1: const pw.FlexColumnWidth(1),
            2: const pw.FlexColumnWidth(1),
            3: const pw.FlexColumnWidth(1),
            4: const pw.FlexColumnWidth(80),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.blue900),
              children: [
                _buildTableCell('Bike ID', isHeader: true),
                _buildTableCell('Total Rentals', isHeader: true),
                _buildTableCell('Total Time', isHeader: true),
                _buildTableCell('Revenue', isHeader: true),
                _buildTableCell('Status', isHeader: true),
              ],
            ),
            ...data.bikeStatistics.map(
              (stat) => pw.TableRow(
                children: [
                  _buildTableCell(stat.bikeId),
                  _buildTableCell(stat.totalRentals.toString()),
                  _buildTableCell('${stat.totalRentalTime} min'),
                  _buildTableCell(
                    '\$${stat.revenueGenerated.toStringAsFixed(2)}',
                  ),
                  _buildTableCell(stat.currentStatus),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildTableCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 10 : 9,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 16),
      child: pw.Text(
        'Page ${context.pageNumber} of ${context.pagesCount}',
        style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
      ),
    );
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
    return '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} '
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

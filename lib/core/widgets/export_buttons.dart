import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/export/export_data.dart';
import '../services/excel_export_service.dart';
import '../services/file_service.dart';
import '../services/pdf_export_service.dart';
import '../services/share_service.dart';

/// Reusable export buttons widget for reports.
class ExportButtons extends ConsumerStatefulWidget {
  const ExportButtons({
    required this.exportData,
    required this.reportType,
    super.key,
  });

  final ExportData exportData;
  final ReportType reportType;

  @override
  ConsumerState<ExportButtons> createState() => _ExportButtonsState();
}

class _ExportButtonsState extends ConsumerState<ExportButtons> {
  bool _isExportingPdf = false;
  bool _isExportingExcel = false;

  Future<void> _exportPdf() async {
    setState(() => _isExportingPdf = true);

    try {
      // Request storage permission
      final hasPermission = await FileService.instance
          .requestStoragePermission();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Storage permission is required')),
          );
        }
        return;
      }

      // Generate PDF
      final file = await PdfExportService.instance.generatePdf(
        widget.exportData,
      );

      if (mounted) {
        _showExportSuccessDialog(file, 'PDF');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to export PDF: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }

  Future<void> _exportExcel() async {
    setState(() => _isExportingExcel = true);

    try {
      // Request storage permission
      final hasPermission = await FileService.instance
          .requestStoragePermission();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Storage permission is required')),
          );
        }
        return;
      }

      // Generate Excel
      final file = await ExcelExportService.instance.generateExcel(
        widget.exportData,
      );

      if (mounted) {
        _showExportSuccessDialog(file, 'Excel');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to export Excel: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingExcel = false);
      }
    }
  }

  void _showExportSuccessDialog(File file, String format) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$format Export Successful'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 48),
            const SizedBox(height: 16),
            Text('File saved as:'),
            const SizedBox(height: 4),
            Text(
              file.path.split('/').last,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text('Size: ${_formatFileSize(file)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _shareFile(file.path);
            },
            child: const Text('Share'),
          ),
        ],
      ),
    );
  }

  Future<void> _shareFile(String filePath) async {
    try {
      await ShareService.instance.shareFile(
        filePath: filePath,
        subject: '${_getReportTitle(widget.reportType)} Report',
        text: 'Attached is the ${_getReportTitle(widget.reportType)} report.',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to share file: $e')));
      }
    }
  }

  String _formatFileSize(File file) {
    final bytes = file.lengthSync();
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _getReportTitle(ReportType type) {
    switch (type) {
      case ReportType.daily:
        return 'Daily';
      case ReportType.weekly:
        return 'Weekly';
      case ReportType.monthly:
        return 'Monthly';
      case ReportType.bikeStatistics:
        return 'Bike Statistics';
      case ReportType.rentalHistory:
        return 'Rental History';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: _isExportingPdf ? null : _exportPdf,
            icon: _isExportingPdf
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf),
            label: Text(_isExportingPdf ? 'Exporting...' : 'Export PDF'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: _isExportingExcel ? null : _exportExcel,
            icon: _isExportingExcel
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.table_chart),
            label: Text(_isExportingExcel ? 'Exporting...' : 'Export Excel'),
          ),
        ),
      ],
    );
  }
}

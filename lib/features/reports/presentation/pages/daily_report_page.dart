import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/export/export_data.dart';
import '../../../../core/widgets/chart_placeholder.dart';
import '../../../../core/widgets/export_buttons.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';
import '../providers/reports_providers.dart';
import '../widgets/report_widgets.dart';

class DailyReportPage extends ConsumerStatefulWidget {
  const DailyReportPage({super.key});

  @override
  ConsumerState<DailyReportPage> createState() => _DailyReportPageState();
}

class _DailyReportPageState extends ConsumerState<DailyReportPage> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<ExportData> _prepareExportData(RangeReport data) async {
    final settings = await ref.read(settingsForReportsProvider.future);
    final businessName = settings?.businessName ?? 'Bike Rental';

    // Get rentals for the date range
    final rentals = await ref
        .read(rentalRepositoryProviderForReports)
        .getCompletedRentalsInRange(
          startDate: _selectedDate,
          endDate: _selectedDate,
        );

    // Get bike statistics
    final bikeStats = await ref
        .read(reportRepositoryProvider)
        .getAllBikeStatistics();

    // Convert to export format
    final exportRentals = rentals
        .map(
          (r) => ExportRental(
            bikeId: r.bikeId.toString(),
            customerName: r.customerName,
            startTime: r.startTime,
            endTime: r.endTime,
            duration: r.durationMinutes,
            pricePerUnit: r.pricePerUnit,
            totalAmount: r.totalAmount,
            status: r.status,
          ),
        )
        .toList();

    final exportBikeStats = bikeStats
        .map(
          (s) => ExportBikeStatistic(
            bikeId: s.bikeBusinessId,
            totalRentals: s.totalRentals,
            totalRentalTime: s.totalMinutes,
            revenueGenerated: s.totalRevenue,
            currentStatus: s.currentStatus,
          ),
        )
        .toList();

    final summary = ExportSummary(
      totalIncome: data.income,
      completedRentals: data.completedRentals,
      activeRentals: data.activeRentals,
      averageDuration: data.averageDurationMinutes.toDouble(),
      mostUsedBike: data.mostUsedBikeLabel,
    );

    return ExportData(
      businessName: businessName,
      reportType: ReportType.daily,
      generatedDate: DateTime.now(),
      phoneNumber: settings?.phoneNumber,
      address: settings?.address,
      summary: summary,
      rentals: exportRentals,
      bikeStatistics: exportBikeStats,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency =
        ref.watch(settingsForReportsProvider).valueOrNull?.currency ?? 'ETB';
    final moneyFmt = NumberFormat.currency(
      symbol: '$currency ',
      decimalDigits: 2,
    );
    final scheme = Theme.of(context).colorScheme;

    return ReportScaffold<RangeReport>(
      title: 'Daily Report',
      futureProvider: dailyReportProvider(_selectedDate),
      emptyLabel: 'No rentals on this day.',
      emptyHint: 'Choose another date or record some rentals.',
      filterBuilder: (changed) {
        return _DateFilterCard(
          title: 'Date',
          value: DateFormat.yMMMMEEEEd().format(_selectedDate),
          onTap: _pickDate,
          onRefresh: () => ref.invalidate(dailyReportProvider(_selectedDate)),
        );
      },
      bodyBuilder: (context, data) {
        final metrics =
            <
              ({
                IconData icon,
                Color color,
                String title,
                String value,
                String? subtitle,
              })
            >[
              (
                icon: Icons.payments_rounded,
                color: scheme.primary,
                title: "Today's Income",
                value: moneyFmt.format(data.income),
                subtitle: null,
              ),
              (
                icon: Icons.check_circle_rounded,
                color: scheme.tertiary,
                title: 'Completed Rentals',
                value: data.completedRentals.toString(),
                subtitle: null,
              ),
              (
                icon: Icons.play_circle_fill_rounded,
                color: scheme.error,
                title: 'Active Rentals',
                value: data.activeRentals.toString(),
                subtitle: null,
              ),
              (
                icon: Icons.timer_outlined,
                color: scheme.secondary,
                title: 'Avg Rental Duration',
                value: formatMinutes(data.averageDurationMinutes),
                subtitle: null,
              ),
              (
                icon: Icons.two_wheeler_rounded,
                color: Color.lerp(scheme.tertiary, scheme.secondary, 0.3)!,
                title: 'Most Used Bike',
                value: data.mostUsedBikeLabel ?? '—',
                subtitle: null,
              ),
              (
                icon: Icons.check_box_rounded,
                color: scheme.primary,
                title: 'Available Bikes',
                value: data.availableBikes.toString(),
                subtitle: null,
              ),
              (
                icon: Icons.build_rounded,
                color: Color.lerp(scheme.tertiary, scheme.error, 0.35)!,
                title: 'Maintenance Bikes',
                value: data.maintenanceBikes.toString(),
                subtitle: null,
              ),
            ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MetricsGrid(metrics: metrics),
            const SizedBox(height: 24),
            const SimulatedBarChart(
              title: 'Daily Income',
              maxValue: 1,
              data: [
                (label: 'Mon', value: 0),
                (label: 'Tue', value: 0),
                (label: 'Wed', value: 0),
                (label: 'Thu', value: 0),
                (label: 'Fri', value: 0),
                (label: 'Sat', value: 0),
                (label: 'Sun', value: 0),
              ],
            ),
            const SizedBox(height: 12),
            ChartPlaceholder(
              title: 'Daily Income Chart',
              hint: 'Install a chart package and wire up historical data here.',
            ),
            const SizedBox(height: 16),
            FutureBuilder<ExportData>(
              future: _prepareExportData(data),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const SizedBox.shrink();
                }
                final exportData = snapshot.data;
                if (exportData == null) {
                  return const SizedBox.shrink();
                }
                return ExportButtons(
                  exportData: exportData,
                  reportType: ReportType.daily,
                );
              },
            ),
            SizedBox(height: MediaQuery.paddingOf(context).bottom + 16),
          ],
        );
      },
    );
  }
}

class _DateFilterCard extends StatelessWidget {
  const _DateFilterCard({
    required this.title,
    required this.value,
    required this.onTap,
    this.onRefresh,
  });

  final String title;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 20,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                onPressed: onRefresh,
                tooltip: 'Refresh',
              ),
              const Icon(Icons.edit_calendar_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/export/export_data.dart';
import '../../../../core/widgets/chart_placeholder.dart';
import '../../../../core/widgets/export_buttons.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';
import '../providers/reports_providers.dart';
import '../widgets/report_widgets.dart';

class WeeklyReportPage extends ConsumerStatefulWidget {
  const WeeklyReportPage({super.key});

  @override
  ConsumerState<WeeklyReportPage> createState() => _WeeklyReportPageState();
}

class _WeeklyReportPageState extends ConsumerState<WeeklyReportPage> {
  late DateTime _weekStart;
  late DateTime _weekEnd;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _setToContainingWeek(now);
  }

  void _setToContainingWeek(DateTime date) {
    final local = DateTime(date.year, date.month, date.day);
    final start = local.subtract(Duration(days: local.weekday - 1));
    _weekStart = start;
    _weekEnd = start.add(const Duration(days: 6));
  }

  void _shiftWeek(int weeks) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: 7 * weeks));
      _weekEnd = _weekEnd.add(Duration(days: 7 * weeks));
    });
  }

  Future<void> _pickWeek() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _weekStart,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      helpText: 'Select any day in the week',
    );
    if (picked != null) {
      setState(() => _setToContainingWeek(picked));
    }
  }

  Future<ExportData> _prepareExportData(RangeReport data) async {
    final settings = await ref.read(settingsForReportsProvider.future);
    final businessName = settings?.businessName ?? 'Bike Rental';

    // Get rentals for the date range
    final rentals = await ref
        .read(rentalRepositoryProviderForReports)
        .getCompletedRentalsInRange(startDate: _weekStart, endDate: _weekEnd);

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
      reportType: ReportType.weekly,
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
    final moneyFmtShort = NumberFormat.currency(
      symbol: '$currency ',
      decimalDigits: 0,
    );
    final scheme = Theme.of(context).colorScheme;

    final range = (_weekStart, _weekEnd);

    return ReportScaffold<RangeReport>(
      title: 'Weekly Report',
      futureProvider: weeklyReportProvider(range),
      emptyLabel: 'No rentals in this week.',
      emptyHint: 'Pick another week or record some rentals.',
      filterBuilder: (changed) {
        return _WeekFilterCard(
          weekStart: _weekStart,
          weekEnd: _weekEnd,
          onPrevious: () => _shiftWeek(-1),
          onNext: () => _shiftWeek(1),
          onPick: _pickWeek,
          onRefresh: () => ref.invalidate(weeklyReportProvider(range)),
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
                icon: Icons.savings_rounded,
                color: scheme.primary,
                title: 'Weekly Income',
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
                icon: Icons.trending_up_rounded,
                color: scheme.secondary,
                title: 'Avg Daily Income',
                value: moneyFmtShort.format(data.averageDailyIncome),
                subtitle: null,
              ),
              (
                icon: Icons.timer_outlined,
                color: scheme.error,
                title: 'Avg Rental Duration',
                value: formatMinutes(data.averageDurationMinutes),
                subtitle: null,
              ),
              (
                icon: Icons.two_wheeler_rounded,
                color: Color.lerp(scheme.tertiary, scheme.secondary, 0.35)!,
                title: 'Most Used Bike',
                value: data.mostUsedBikeLabel ?? '—',
                subtitle: null,
              ),
            ];

        // Build daily income series for the 7 days of the week.
        final dailyByDate = <DateTime, DailyIncomeEntry>{
          for (final e in data.dailyIncome)
            DateTime(e.date.year, e.date.month, e.date.day): e,
        };
        final List<({String label, double value})> series = [];
        double maxVal = 0;
        final dayFmt = DateFormat.E();
        for (var i = 0; i < 7; i++) {
          final day = _weekStart.add(Duration(days: i));
          final key = DateTime(day.year, day.month, day.day);
          final entry = dailyByDate[key];
          final v = entry?.income ?? 0;
          if (v > maxVal) maxVal = v;
          series.add((label: dayFmt.format(day), value: v));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MetricsGrid(metrics: metrics),
            const SizedBox(height: 24),
            SimulatedBarChart(
              title: 'Daily Income Summary',
              maxValue: maxVal,
              data: series,
            ),
            const SizedBox(height: 16),
            _DailyIncomeTable(
              entries: [
                for (var i = 0; i < 7; i++)
                  (
                    date: _weekStart.add(Duration(days: i)),
                    income: () {
                      final key = DateTime(
                        _weekStart.add(Duration(days: i)).year,
                        _weekStart.add(Duration(days: i)).month,
                        _weekStart.add(Duration(days: i)).day,
                      );
                      return dailyByDate[key]?.income ?? 0;
                    }(),
                    rentals: () {
                      final key = DateTime(
                        _weekStart.add(Duration(days: i)).year,
                        _weekStart.add(Duration(days: i)).month,
                        _weekStart.add(Duration(days: i)).day,
                      );
                      return dailyByDate[key]?.completedRentals ?? 0;
                    }(),
                  ),
              ],
              moneyFmt: moneyFmtShort,
            ),
            const SizedBox(height: 16),
            ChartPlaceholder(
              title: 'Weekly Income Chart',
              hint: 'Wire to a real line or bar chart package.',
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
                  reportType: ReportType.weekly,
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

class _WeekFilterCard extends StatelessWidget {
  const _WeekFilterCard({
    required this.weekStart,
    required this.weekEnd,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
    this.onRefresh,
  });

  final DateTime weekStart;
  final DateTime weekEnd;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPick;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('MMM d, y');
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Previous week',
              onPressed: onPrevious,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onPick,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Week',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${dateFmt.format(weekStart)} – ${dateFmt.format(weekEnd)}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: 'Next week',
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyIncomeTable extends StatelessWidget {
  const _DailyIncomeTable({required this.entries, required this.moneyFmt});

  final List<({DateTime date, double income, int rentals})> entries;
  final NumberFormat moneyFmt;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('EEE MMM d');
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      'Day',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'Rentals',
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'Income',
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            for (final entry in entries) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(flex: 3, child: Text(dateFmt.format(entry.date))),
                    Expanded(
                      flex: 2,
                      child: Text(
                        entry.rentals.toString(),
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: Text(
                        moneyFmt.format(entry.income),
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (entry != entries.last)
                const Divider(height: 1, indent: 16, endIndent: 16),
            ],
          ],
        ),
      ),
    );
  }
}

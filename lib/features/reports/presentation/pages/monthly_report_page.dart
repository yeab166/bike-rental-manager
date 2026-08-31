import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/export/export_data.dart';
import '../../../../core/widgets/chart_placeholder.dart';
import '../../../../core/widgets/export_buttons.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';
import '../providers/reports_providers.dart';
import '../widgets/report_widgets.dart';

class MonthlyReportPage extends ConsumerStatefulWidget {
  const MonthlyReportPage({super.key});

  @override
  ConsumerState<MonthlyReportPage> createState() => _MonthlyReportPageState();
}

class _MonthlyReportPageState extends ConsumerState<MonthlyReportPage> {
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
  }

  void _shiftMonth(int months) {
    setState(() {
      final newDate = DateTime(_year, _month + months, 1);
      _year = newDate.year;
      _month = newDate.month;
    });
  }

  Future<void> _pickMonth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_year, _month, 1),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      helpText: 'Select a month',
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      fieldLabelText: 'Month',
    );
    if (picked != null) {
      setState(() {
        _year = picked.year;
        _month = picked.month;
      });
    }
  }

  Future<ExportData> _prepareExportData(RangeReport data) async {
    final settings = await ref.read(settingsForReportsProvider.future);
    final businessName = settings?.businessName ?? 'Bike Rental';

    // Get rentals for the date range
    final controller = ReportsController();
    final start = controller.startOfMonth(_year, _month);
    final end = controller.endOfMonth(_year, _month);

    final rentals = await ref
        .read(rentalRepositoryProviderForReports)
        .getCompletedRentalsInRange(startDate: start, endDate: end);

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
      reportType: ReportType.monthly,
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

    final ym = (_year, _month);
    final monthDates = _monthDayDates();

    return ReportScaffold<RangeReport>(
      title: 'Monthly Report',
      futureProvider: monthlyReportProvider(ym),
      emptyLabel: 'No rentals in this month.',
      emptyHint: 'Pick another month or record some rentals.',
      filterBuilder: (changed) {
        return _MonthFilterCard(
          year: _year,
          month: _month,
          onPrevious: () => _shiftMonth(-1),
          onNext: () => _shiftMonth(1),
          onPick: _pickMonth,
          onRefresh: () => ref.invalidate(monthlyReportProvider(ym)),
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
                icon: Icons.account_balance_wallet_rounded,
                color: scheme.primary,
                title: 'Monthly Income',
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
                icon: Icons.timer_outlined,
                color: scheme.secondary,
                title: 'Avg Rental Duration',
                value: formatMinutes(data.averageDurationMinutes),
                subtitle: null,
              ),
              (
                icon: Icons.two_wheeler_rounded,
                color: scheme.error,
                title: 'Most Used Bike',
                value: data.mostUsedBikeLabel ?? '—',
                subtitle: null,
              ),
            ];

        // Build daily income series for all calendar days of the month.
        final dailyByDate = <DateTime, DailyIncomeEntry>{
          for (final e in data.dailyIncome)
            DateTime(e.date.year, e.date.month, e.date.day): e,
        };
        final List<({String label, double value})> series = [];
        double maxVal = 0;
        for (final d in monthDates) {
          final key = DateTime(d.year, d.month, d.day);
          final v = dailyByDate[key]?.income ?? 0;
          if (v > maxVal) maxVal = v;
          series.add((label: d.day.toString(), value: v));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MetricsGrid(metrics: metrics),
            const SizedBox(height: 24),
            _TopBikesCard(topBikes: data.topBikes, moneyFmt: moneyFmtShort),
            const SizedBox(height: 24),
            SimulatedBarChart(
              title: 'Monthly Income (by day)',
              maxValue: maxVal,
              data: series,
            ),
            const SizedBox(height: 16),
            ChartPlaceholder(
              title: 'Monthly Income Chart',
              hint: 'Wire to a real chart package for historical trends.',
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
                  reportType: ReportType.monthly,
                );
              },
            ),
            SizedBox(height: MediaQuery.paddingOf(context).bottom + 16),
          ],
        );
      },
    );
  }

  List<DateTime> _monthDayDates() {
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    return [for (var i = 1; i <= daysInMonth; i++) DateTime(_year, _month, i)];
  }
}

class _MonthFilterCard extends StatelessWidget {
  const _MonthFilterCard({
    required this.year,
    required this.month,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
    this.onRefresh,
  });

  final int year;
  final int month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPick;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('MMMM y');
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Previous month',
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
                        'Month / Year',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dateFmt.format(DateTime(year, month, 1)),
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
              tooltip: 'Next month',
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBikesCard extends StatelessWidget {
  const _TopBikesCard({required this.topBikes, required this.moneyFmt});

  final List<BikeStatistic> topBikes;
  final NumberFormat moneyFmt;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Text(
                'Top 5 Most Used Bikes',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const Divider(height: 1),
            if (topBikes.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: _NoBikesPlaceholder(),
              )
            else
              for (var i = 0; i < topBikes.length; i++) ...[
                _TopBikeRow(
                  index: i + 1,
                  stat: topBikes[i],
                  moneyFmt: moneyFmt,
                ),
                if (i != topBikes.length - 1)
                  const Divider(height: 1, indent: 56, endIndent: 16),
              ],
          ],
        ),
      ),
    );
  }
}

class _NoBikesPlaceholder extends StatelessWidget {
  const _NoBikesPlaceholder();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(Icons.inbox_rounded, color: scheme.outlineVariant),
        const SizedBox(width: 12),
        Text(
          'No completed rentals in this month yet.',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _TopBikeRow extends StatelessWidget {
  const _TopBikeRow({
    required this.index,
    required this.stat,
    required this.moneyFmt,
  });

  final int index;
  final BikeStatistic stat;
  final NumberFormat moneyFmt;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: index <= 3
                  ? [scheme.primary, scheme.secondary, scheme.tertiary][index -
                        1]
                  : scheme.outlineVariant,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              index.toString(),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: index <= 3 ? scheme.onPrimary : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stat.bikeBusinessId,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${stat.totalRentals} rentals',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    StatusBadge(status: stat.currentStatus),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            moneyFmt.format(stat.totalRevenue),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

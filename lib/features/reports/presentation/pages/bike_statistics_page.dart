import 'package:flutter/material.dart';

import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/export/export_data.dart';
import '../../../../core/widgets/chart_placeholder.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/export_buttons.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';
import '../providers/reports_providers.dart';
import '../widgets/report_widgets.dart';

class BikeStatisticsPage extends ConsumerStatefulWidget {
  const BikeStatisticsPage({super.key});

  @override
  ConsumerState<BikeStatisticsPage> createState() => _BikeStatisticsPageState();
}

enum _BikeSortColumn { revenue, rentals, time }

class _BikeStatisticsPageState extends ConsumerState<BikeStatisticsPage> {
  _BikeSortColumn _sortColumn = _BikeSortColumn.revenue;
  bool _desc = true;

  List<BikeStatistic> _sorted(List<BikeStatistic> data) {
    final list = List<BikeStatistic>.from(data);
    int Function(BikeStatistic, BikeStatistic) cmp;
    switch (_sortColumn) {
      case _BikeSortColumn.revenue:
        cmp = (a, b) => a.totalRevenue.compareTo(b.totalRevenue);
        break;
      case _BikeSortColumn.rentals:
        cmp = (a, b) => a.totalRentals.compareTo(b.totalRentals);
        break;
      case _BikeSortColumn.time:
        cmp = (a, b) => a.totalMinutes.compareTo(b.totalMinutes);
        break;
    }
    list.sort((a, b) => _desc ? -cmp(a, b) : cmp(a, b));
    return list;
  }

  void _setSort(_BikeSortColumn column) {
    setState(() {
      if (_sortColumn == column) {
        _desc = !_desc;
      } else {
        _sortColumn = column;
        _desc = true;
      }
    });
  }

  Future<ExportData> _prepareExportData(List<BikeStatistic> bikeStats) async {
    final settings = await ref.read(settingsForReportsProvider.future);
    final businessName = settings?.businessName ?? 'Bike Rental';

    // Get all completed rentals
    final rentals = await ref
        .read(rentalRepositoryProviderForReports)
        .getCompletedRentals();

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

    // Calculate summary
    final totalIncome = rentals.isEmpty
        ? 0.0
        : rentals.fold<double>(0, (s, r) => s + r.totalAmount);
    final totalMinutes = rentals.isEmpty
        ? 0
        : rentals.fold<int>(0, (s, r) => s + r.durationMinutes);
    final averageDuration = rentals.isEmpty
        ? 0.0
        : totalMinutes / rentals.length;

    final summary = ExportSummary(
      totalIncome: totalIncome,
      completedRentals: rentals.length,
      activeRentals: 0,
      averageDuration: averageDuration,
      mostUsedBike: null,
    );

    return ExportData(
      businessName: businessName,
      reportType: ReportType.bikeStatistics,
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
      decimalDigits: 0,
    );
    final moneyFmtLong = NumberFormat.currency(
      symbol: '$currency ',
      decimalDigits: 2,
    );
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('Bike Statistics')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(allBikeStatisticsProvider),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Text(
                    'Sort by',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _SortChip(
                    label: 'Revenue',
                    selected: _sortColumn == _BikeSortColumn.revenue,
                    desc: _desc,
                    onTap: () => _setSort(_BikeSortColumn.revenue),
                  ),
                  const SizedBox(width: 6),
                  _SortChip(
                    label: 'Rentals',
                    selected: _sortColumn == _BikeSortColumn.rentals,
                    desc: _desc,
                    onTap: () => _setSort(_BikeSortColumn.rentals),
                  ),
                  const SizedBox(width: 6),
                  _SortChip(
                    label: 'Time',
                    selected: _sortColumn == _BikeSortColumn.time,
                    desc: _desc,
                    onTap: () => _setSort(_BikeSortColumn.time),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => ref.invalidate(allBikeStatisticsProvider),
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: 'Refresh',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ref
                  .watch(allBikeStatisticsProvider)
                  .when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (e, _) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 60),
                      child: Column(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 56,
                            color: scheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Could not load bike statistics.',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.tonal(
                            onPressed: () =>
                                ref.invalidate(allBikeStatisticsProvider),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                    data: (data) {
                      if (data.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 60),
                          child: EmptyStateWidget(
                            icon: Icons.pedal_bike_outlined,
                            title: 'No bikes registered yet.',
                            message:
                                'Add bikes and record rentals to see statistics.',
                          ),
                        );
                      }
                      final sorted = _sorted(data);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _StatsSummaryBar(stats: data, moneyFmt: moneyFmtLong),
                          const SizedBox(height: 20),
                          SimulatedBarChart(
                            title: 'Top Bikes by Revenue',
                            maxValue: sorted.isEmpty
                                ? 1
                                : sorted.first.totalRevenue,
                            data: sorted
                                .take(10)
                                .map(
                                  (s) => (
                                    label: s.bikeBusinessId,
                                    value: s.totalRevenue,
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 16),
                          _BikeStatsList(stats: sorted, moneyFmt: moneyFmt),
                          const SizedBox(height: 16),
                          ChartPlaceholder(
                            title: 'Bike Usage Chart',
                            hint:
                                'Install a chart package and wire up per-bike revenue/time series.',
                          ),
                          const SizedBox(height: 16),
                          FutureBuilder<ExportData>(
                            future: _prepareExportData(data),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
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
                                reportType: ReportType.bikeStatistics,
                              );
                            },
                          ),
                          SizedBox(
                            height: MediaQuery.paddingOf(context).bottom + 16,
                          ),
                        ],
                      );
                    },
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.selected,
    required this.desc,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool desc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primaryContainer
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: selected
                    ? Theme.of(context).colorScheme.onPrimaryContainer
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              Icon(
                desc
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                size: 16,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatsSummaryBar extends StatelessWidget {
  const _StatsSummaryBar({required this.stats, required this.moneyFmt});

  final List<BikeStatistic> stats;
  final NumberFormat moneyFmt;

  @override
  Widget build(BuildContext context) {
    final totalRevenue = stats.isEmpty
        ? 0.0
        : stats.fold<double>(0, (sum, s) => sum + s.totalRevenue);
    final totalRentals = stats.isEmpty
        ? 0
        : stats.fold<int>(0, (sum, s) => sum + s.totalRentals);
    final totalMinutes = stats.isEmpty
        ? 0
        : stats.fold<int>(0, (sum, s) => sum + s.totalMinutes);
    final scheme = Theme.of(context).colorScheme;

    return MetricsGrid(
      metrics: [
        (
          icon: Icons.attach_money_rounded,
          color: scheme.primary,
          title: 'Total Revenue',
          value: moneyFmt.format(totalRevenue),
          subtitle: null,
        ),
        (
          icon: Icons.two_wheeler_rounded,
          color: scheme.tertiary,
          title: 'Total Rentals',
          value: totalRentals.toString(),
          subtitle: null,
        ),
        (
          icon: Icons.timer_outlined,
          color: scheme.secondary,
          title: 'Total Ride Time',
          value: formatMinutes(totalMinutes),
          subtitle: null,
        ),
      ],
    );
  }
}

class _BikeStatsList extends StatelessWidget {
  const _BikeStatsList({required this.stats, required this.moneyFmt});

  final List<BikeStatistic> stats;
  final NumberFormat moneyFmt;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (var i = 0; i < stats.length; i++) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      (i + 1).toString(),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                stats[i].bikeBusinessId,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            StatusBadge(status: stats[i].currentStatus),
                          ],
                        ),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final wide = constraints.maxWidth >= 420;
                            if (wide) {
                              return Row(
                                children: [
                                  Expanded(
                                    child: _InfoTile(
                                      icon: Icons.receipt_long_rounded,
                                      label: 'Rentals',
                                      value: stats[i].totalRentals.toString(),
                                    ),
                                  ),
                                  Expanded(
                                    child: _InfoTile(
                                      icon: Icons.timer_outlined,
                                      label: 'Time',
                                      value: formatMinutes(
                                        stats[i].totalMinutes,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: _InfoTile(
                                      icon: Icons.payments_rounded,
                                      label: 'Revenue',
                                      value: moneyFmt.format(
                                        stats[i].totalRevenue,
                                      ),
                                      primary: true,
                                    ),
                                  ),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _InfoTile(
                                        icon: Icons.receipt_long_rounded,
                                        label: 'Rentals',
                                        value: stats[i].totalRentals.toString(),
                                      ),
                                    ),
                                    Expanded(
                                      child: _InfoTile(
                                        icon: Icons.timer_outlined,
                                        label: 'Time',
                                        value: formatMinutes(
                                          stats[i].totalMinutes,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                _InfoTile(
                                  icon: Icons.payments_rounded,
                                  label: 'Revenue',
                                  value: moneyFmt.format(stats[i].totalRevenue),
                                  primary: true,
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (i != stats.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = primary
        ? Theme.of(context).textTheme.titleSmall?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w700,
          )
        : Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 2),
            Text(value, style: style),
          ],
        ),
      ],
    );
  }
}

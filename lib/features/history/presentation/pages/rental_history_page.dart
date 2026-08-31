import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/export/export_data.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/export_buttons.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../rentals/domain/entities/rental_entity.dart';
import '../../../rentals/domain/repositories/rental_repository.dart';
import '../providers/rental_history_providers.dart';

class RentalHistoryPage extends ConsumerStatefulWidget {
  const RentalHistoryPage({super.key});

  @override
  ConsumerState<RentalHistoryPage> createState() => _RentalHistoryPageState();
}

class _RentalHistoryPageState extends ConsumerState<RentalHistoryPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(rentalHistoryControllerProvider.notifier).loadHistory();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<ExportData> _prepareExportData(List<RentalEntity> rentals) async {
    final settings = await ref.read(settingsForHistoryProvider.future);
    final businessName = settings?.businessName ?? 'Bike Rental';

    // Get bike statistics
    final bikeStats = await ref.read(bikeRepositoryForHistory).getAllBikes();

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
            bikeId: s.bikeId,
            totalRentals: 0,
            totalRentalTime: 0,
            revenueGenerated: 0.0,
            currentStatus: s.availabilityStatus,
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
      reportType: ReportType.rentalHistory,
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
    final state = ref.watch(rentalHistoryControllerProvider);
    final rentals = state.filteredRentals;
    final currency = state.settings?.currency ?? 'ETB';

    return Scaffold(
      appBar: navigationAppBar(
        context,
        title: const Text('Rental History'),
        actions: [
          if (state.dateFilterPreset != DateFilterPreset.all ||
              state.searchTerm.isNotEmpty)
            IconButton(
              tooltip: 'Clear filters',
              onPressed: () {
                _searchController.clear();
                ref
                    .read(rentalHistoryControllerProvider.notifier)
                    .clearFilters();
              },
              icon: const Icon(Icons.filter_alt_off_rounded),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref
            .read(rentalHistoryControllerProvider.notifier)
            .loadHistory(refresh: true),
        child: state.isLoading && !state.isRefreshing
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (state.errorMessage != null)
                            _ErrorBanner(message: state.errorMessage!),
                          _StatisticsSection(
                            stats: state.stats,
                            currency: currency,
                          ),
                          const SizedBox(height: 16),
                          _SearchField(
                            controller: _searchController,
                            onChanged: (value) => ref
                                .read(rentalHistoryControllerProvider.notifier)
                                .updateSearch(value),
                          ),
                          const SizedBox(height: 12),
                          _FilterChipsRow(
                            preset: state.dateFilterPreset,
                            customStart: state.customStartDate,
                            customEnd: state.customEndDate,
                            onSelect: (preset) => ref
                                .read(rentalHistoryControllerProvider.notifier)
                                .setDateFilter(preset),
                            onPickCustomRange: () =>
                                _pickCustomDateRange(context),
                          ),
                          const SizedBox(height: 12),
                          FutureBuilder<ExportData>(
                            future: _prepareExportData(rentals),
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
                                reportType: ReportType.rentalHistory,
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${rentals.length} rental${rentals.length == 1 ? '' : 's'}',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                  if (rentals.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: _buildEmptyState(state),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      sliver: SliverList.separated(
                        itemCount: rentals.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final rental = rentals[index];
                          return _RentalHistoryCard(
                            rental: rental,
                            bikeIdLabel:
                                state.bikeIdLookup[rental.bikeId] ??
                                rental.bikeId.toString(),
                            currency: currency,
                          );
                        },
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _buildEmptyState(RentalHistoryState state) {
    if (state.searchTerm.isNotEmpty ||
        state.dateFilterPreset != DateFilterPreset.all) {
      return EmptyStateWidget(
        icon: Icons.filter_list_off_rounded,
        title: 'No rentals match',
        message: 'Try clearing filters or searching for something else.',
      );
    }
    return const EmptyStateWidget(
      icon: Icons.history_rounded,
      title: 'No rental history yet',
      message: 'Completed rentals will appear here after you finish a rental.',
    );
  }

  Future<void> _pickCustomDateRange(BuildContext context) async {
    final now = DateTime.now();
    final currentState = ref.read(rentalHistoryControllerProvider);
    final initialStart =
        currentState.customStartDate ?? now.subtract(const Duration(days: 7));
    final initialEnd = currentState.customEndDate ?? now;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRange: DateTimeRange(start: initialStart, end: initialEnd),
      helpText: 'Select rental period',
    );

    if (picked != null) {
      await ref
          .read(rentalHistoryControllerProvider.notifier)
          .setCustomRange(picked.start, picked.end);
    }
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
        ),
      ),
    );
  }
}

class _StatisticsSection extends StatelessWidget {
  const _StatisticsSection({required this.stats, required this.currency});

  final RentalHistoryStats stats;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = <_StatItem>[
      _StatItem(
        label: 'Completed Rentals',
        value: stats.completedRentals.toString(),
        icon: Icons.check_circle_outline_rounded,
        color: scheme.tertiary,
      ),
      _StatItem(
        label: 'Total Income',
        value: NumberFormat.currency(
          symbol: '$currency ',
          decimalDigits: 2,
        ).format(stats.totalIncome),
        icon: Icons.payments_rounded,
        color: scheme.primary,
      ),
      _StatItem(
        label: 'Average Duration',
        value: _formatDuration(stats.averageDurationMinutes),
        icon: Icons.schedule_rounded,
        color: scheme.secondary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth > 720
            ? (constraints.maxWidth - 32) / 3
            : (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items
              .map(
                (item) => SizedBox(
                  width: cardWidth,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: item.color.withValues(
                                  alpha: 0.15,
                                ),
                                child: Icon(
                                  item.icon,
                                  size: 18,
                                  color: item.color,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          FittedBox(
                            alignment: Alignment.centerLeft,
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.value,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  String _formatDuration(int minutes) {
    if (minutes <= 0) return '0 min';
    final h = minutes ~/ 60;
    final m = minutes.remainder(60);
    if (h == 0) return '$m min';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }
}

class _StatItem {
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: const InputDecoration(
        labelText: 'Search by Bike ID or Customer',
        prefixIcon: Icon(Icons.search_rounded),
      ),
      textInputAction: TextInputAction.search,
    );
  }
}

class _FilterChipsRow extends StatelessWidget {
  const _FilterChipsRow({
    required this.preset,
    required this.customStart,
    required this.customEnd,
    required this.onSelect,
    required this.onPickCustomRange,
  });

  final DateFilterPreset preset;
  final DateTime? customStart;
  final DateTime? customEnd;
  final ValueChanged<DateFilterPreset> onSelect;
  final VoidCallback onPickCustomRange;

  String get customLabel {
    if (customStart == null && customEnd == null) return 'Custom';
    final fmt = DateFormat('MMM d');
    if (customStart != null && customEnd != null) {
      return '${fmt.format(customStart!)} – ${fmt.format(customEnd!)}';
    }
    if (customStart != null) return 'From ${fmt.format(customStart!)}';
    return 'Until ${fmt.format(customEnd!)}';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(
            label: 'All',
            selected: preset == DateFilterPreset.all,
            onSelected: (_) => onSelect(DateFilterPreset.all),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Today',
            selected: preset == DateFilterPreset.today,
            onSelected: (_) => onSelect(DateFilterPreset.today),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Yesterday',
            selected: preset == DateFilterPreset.yesterday,
            onSelected: (_) => onSelect(DateFilterPreset.yesterday),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Last 7 Days',
            selected: preset == DateFilterPreset.last7Days,
            onSelected: (_) => onSelect(DateFilterPreset.last7Days),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'This Month',
            selected: preset == DateFilterPreset.thisMonth,
            onSelected: (_) => onSelect(DateFilterPreset.thisMonth),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: customLabel,
            selected: preset == DateFilterPreset.custom,
            onSelected: (_) => onPickCustomRange(),
            avatar: const Icon(Icons.calendar_month_rounded, size: 16),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.avatar,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      avatar: avatar,
      showCheckmark: false,
    );
  }
}

class _RentalHistoryCard extends StatelessWidget {
  const _RentalHistoryCard({
    required this.rental,
    required this.bikeIdLabel,
    required this.currency,
  });

  final RentalEntity rental;
  final String bikeIdLabel;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('MMM d, y');
    final timeFmt = DateFormat('HH:mm');
    final totalFmt = NumberFormat.currency(
      symbol: '$currency ',
      decimalDigits: 2,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/history/${rental.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bikeIdLabel,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rental.customerName,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(status: rental.status),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth > 420;
                  if (wide) {
                    return Row(
                      children: [
                        Expanded(
                          child: _InfoTile(
                            icon: Icons.event_rounded,
                            label: 'Rental Date',
                            value: dateFmt.format(rental.startTime.toLocal()),
                          ),
                        ),
                        Expanded(
                          child: _InfoTile(
                            icon: Icons.access_time_rounded,
                            label: 'Start – End',
                            value:
                                '${timeFmt.format(rental.startTime.toLocal())} – ${timeFmt.format((rental.endTime ?? rental.startTime).toLocal())}',
                          ),
                        ),
                        Expanded(
                          child: _InfoTile(
                            icon: Icons.timer_rounded,
                            label: 'Duration',
                            value: _formatMinutes(rental.durationMinutes),
                          ),
                        ),
                        Expanded(
                          child: _InfoTile(
                            icon: Icons.payments_rounded,
                            label: 'Total',
                            value: totalFmt.format(rental.totalAmount),
                            isPrimary: true,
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
                              icon: Icons.event_rounded,
                              label: 'Rental Date',
                              value: dateFmt.format(rental.startTime.toLocal()),
                            ),
                          ),
                          Expanded(
                            child: _InfoTile(
                              icon: Icons.access_time_rounded,
                              label: 'Start – End',
                              value:
                                  '${timeFmt.format(rental.startTime.toLocal())} – ${timeFmt.format((rental.endTime ?? rental.startTime).toLocal())}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _InfoTile(
                              icon: Icons.timer_rounded,
                              label: 'Duration',
                              value: _formatMinutes(rental.durationMinutes),
                            ),
                          ),
                          Expanded(
                            child: _InfoTile(
                              icon: Icons.payments_rounded,
                              label: 'Total',
                              value: totalFmt.format(rental.totalAmount),
                              isPrimary: true,
                            ),
                          ),
                        ],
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

  String _formatMinutes(int minutes) {
    if (minutes <= 0) return '0 min';
    final h = minutes ~/ 60;
    final m = minutes.remainder(60);
    if (h == 0) return '$m min';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.isPrimary = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final valueColor = isPrimary ? scheme.primary : scheme.onSurface;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: scheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: valueColor,
                  fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

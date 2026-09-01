import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/empty_state.dart';
import '../../../rentals/domain/entities/rental_entity.dart';
import '../../../settings/presentation/providers/money_visibility_provider.dart';
import '../providers/dashboard_providers.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => _loadDashboardData());
  }

  Future<void> _loadDashboardData() async {
    await ref.read(dashboardControllerProvider.notifier).loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardControllerProvider);
    final showIncome = ref.watch(moneyVisibilityProvider);
    final greeting = formatGreeting(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                Icons.pedal_bike_rounded,
                size: 20,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(child: Text('Bike Rental Manager')),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            onPressed: () => context.push('/rentals'),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref
            .read(dashboardControllerProvider.notifier)
            .loadDashboardData(refresh: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeaderSection(
                businessName:
                    state.settings?.businessName ?? 'Bike Rental Manager',
                greeting: greeting,
                dateLabel: _formatDate(DateTime.now()),
              ),
              const SizedBox(height: 24),
              Text(
                "Today's Summary",
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (state.isLoading && !state.isRefreshing)
                const SizedBox(
                  height: 180,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.errorMessage != null)
                _ErrorState(message: state.errorMessage!)
              else
                _SummaryGrid(
                  todayIncome: state.todayIncome,
                  totalBikes: state.totalBikes,
                  availableBikes: state.availableBikes,
                  activeRentals: state.activeRentalsCount,
                  currency: state.settings?.currency ?? 'ETB',
                  showIncome: showIncome,
                  onToggleIncome: () => ref
                      .read(moneyVisibilityProvider.notifier)
                      .toggleVisibility(),
                ),
              const SizedBox(height: 24),
              Text(
                'Quick Actions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _QuickActionsGrid(),
              const SizedBox(height: 24),
              Text(
                'Active Rentals',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (state.activeRentals.isEmpty)
                const EmptyStateWidget(
                  icon: Icons.pedal_bike_outlined,
                  title: 'No active rentals',
                  message: 'Any rentals in progress will appear here.',
                )
              else
                _ActiveRentalsList(
                  rentals: state.activeRentals,
                  bikeIdLookup: state.bikeIdLookup,
                ),
              const SizedBox(height: 24),
              Text(
                "Today's Statistics",
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _StatisticCard(
                completedRentals: state.completedRentalsToday,
                averageDuration: state.averageRentalDurationMinutes,
                mostUsedBike: state.mostUsedBikeLabel,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
}

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({
    required this.businessName,
    required this.greeting,
    required this.dateLabel,
  });

  final String businessName;
  final String greeting;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              businessName,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              '$greeting • $dateLabel',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({
    required this.todayIncome,
    required this.totalBikes,
    required this.availableBikes,
    required this.activeRentals,
    required this.currency,
    required this.showIncome,
    required this.onToggleIncome,
  });

  final double todayIncome;
  final int totalBikes;
  final int availableBikes;
  final int activeRentals;
  final String currency;
  final bool showIncome;
  final VoidCallback onToggleIncome;

  @override
  Widget build(BuildContext context) {
    final items = <_SummaryCardData>[
      _SummaryCardData(
        title: 'Today\'s Income',
        value: showIncome ? todayIncome.toStringAsFixed(2) : '****',
        icon: Icons.attach_money_rounded,
        color: Theme.of(context).colorScheme.primary,
        leadingAction: IconButton(
          tooltip: showIncome ? 'Hide income' : 'Show income',
          onPressed: onToggleIncome,
          icon: Icon(
            showIncome
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ),
      _SummaryCardData(
        title: 'Total Bikes',
        value: totalBikes.toString(),
        icon: Icons.pedal_bike_rounded,
        color: Theme.of(context).colorScheme.secondary,
      ),
      _SummaryCardData(
        title: 'Available Bikes',
        value: availableBikes.toString(),
        icon: Icons.check_circle_outline_rounded,
        color: Theme.of(context).colorScheme.tertiary,
      ),
      _SummaryCardData(
        title: 'Active Rentals',
        value: activeRentals.toString(),
        icon: Icons.play_circle_fill_rounded,
        color: Theme.of(context).colorScheme.error,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth > 700
            ? (constraints.maxWidth - 36) / 4
            : (constraints.maxWidth - 24) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items.map((item) {
            return SizedBox(
              width: cardWidth,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: item.color.withValues(alpha: 0.16),
                            child: Icon(item.icon, color: item.color),
                          ),
                          if (item.leadingAction != null) item.leadingAction!,
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        item.title,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.title == 'Today\'s Income'
                            ? '$currency ${item.value}'
                            : item.value,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _SummaryCardData {
  const _SummaryCardData({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.leadingAction,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Widget? leadingAction;
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid();

  @override
  Widget build(BuildContext context) {
    final actions = <_QuickActionData>[
      _QuickActionData(
        label: 'New Rental',
        icon: Icons.add_circle_outline_rounded,
        route: '/rentals/new',
      ),
      _QuickActionData(
        label: 'Manage Bikes',
        icon: Icons.pedal_bike_rounded,
        route: '/bikes',
      ),
      _QuickActionData(
        label: 'Rental History',
        icon: Icons.history_rounded,
        route: '/history',
      ),
      _QuickActionData(
        label: 'Reports',
        icon: Icons.analytics_outlined,
        route: '/reports',
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 2.5,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) {
        final action = actions[index];
        return FilledButton.icon(
          onPressed: () => context.push(action.route),
          icon: Icon(action.icon),
          label: Text(action.label),
        );
      },
    );
  }
}

class _QuickActionData {
  const _QuickActionData({
    required this.label,
    required this.icon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final String route;
}

class _ActiveRentalsList extends StatelessWidget {
  const _ActiveRentalsList({required this.rentals, required this.bikeIdLookup});

  final List<RentalEntity> rentals;
  final Map<int, String> bikeIdLookup;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rentals.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final rental = rentals[index];
        return Card(
          child: ListTile(
            title: Text(bikeIdLookup[rental.bikeId] ?? 'Bike ${rental.bikeId}'),
            subtitle: Text(
              '${rental.customerName} • ${_formatDuration(rental.startTime)}',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/rentals/${rental.id}'),
          ),
        );
      },
    );
  }

  String _formatDuration(DateTime startTime) {
    final elapsed = DateTime.now().difference(startTime);
    final hours = elapsed.inHours;
    final minutes = elapsed.inMinutes.remainder(60);
    return '$hours h $minutes m';
  }
}

class _StatisticCard extends StatelessWidget {
  const _StatisticCard({
    required this.completedRentals,
    required this.averageDuration,
    required this.mostUsedBike,
  });

  final int completedRentals;
  final int averageDuration;
  final String mostUsedBike;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _StatRow(
              label: 'Completed Rentals Today',
              value: completedRentals.toString(),
            ),
            const SizedBox(height: 8),
            _StatRow(
              label: 'Average Rental Duration',
              value: '$averageDuration min',
            ),
            const SizedBox(height: 8),
            _StatRow(label: 'Most Used Bike Today', value: mostUsedBike),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label)),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
        ),
      ),
    );
  }
}

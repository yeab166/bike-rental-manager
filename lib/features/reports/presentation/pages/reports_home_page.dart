import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/navigation_app_bar.dart';

class ReportsHomePage extends StatelessWidget {
  const ReportsHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('Reports')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 820 ? 2 : 1;
              return GridView.count(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.35,
                children: const [
                  _ReportCard(
                    title: 'Daily Report',
                    description:
                        'Income, rentals, and averages for a single day.',
                    icon: Icons.today_rounded,
                    route: '/reports/daily',
                    colorSeed: 0,
                  ),
                  _ReportCard(
                    title: 'Weekly Report',
                    description: 'Weekly income, averages, and daily summary.',
                    icon: Icons.date_range_rounded,
                    route: '/reports/weekly',
                    colorSeed: 1,
                  ),
                  _ReportCard(
                    title: 'Monthly Report',
                    description: 'Monthly income, top bikes, and averages.',
                    icon: Icons.calendar_month_rounded,
                    route: '/reports/monthly',
                    colorSeed: 2,
                  ),
                  _ReportCard(
                    title: 'Bike Statistics',
                    description: 'Per-bike rentals, time, and revenue.',
                    icon: Icons.pedal_bike_rounded,
                    route: '/reports/bikes',
                    colorSeed: 3,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.route,
    required this.colorSeed,
  });

  final String title;
  final String description;
  final IconData icon;
  final String route;
  final int colorSeed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = <Color>[
      scheme.primary,
      scheme.tertiary,
      scheme.secondary,
      Color.lerp(scheme.tertiary, scheme.error, 0.3)!,
    ];
    final color = colors[colorSeed % colors.length];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(route),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Text(
                  description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Open',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, color: color),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Wraps the 7 main metrics into a responsive grid.
class MetricsGrid extends StatelessWidget {
  const MetricsGrid({super.key, required this.metrics, this.crossAxisCount});

  final List<
    ({IconData icon, Color color, String title, String value, String? subtitle})
  >
  metrics;
  final int? crossAxisCount;

  @override
  Widget build(BuildContext context) {
    final count =
        crossAxisCount ?? (MediaQuery.sizeOf(context).width >= 720 ? 3 : 2);

    return _MetricsGridFixed(metrics: metrics, crossAxisCount: count);
  }
}

class _MetricsGridFixed extends StatelessWidget {
  const _MetricsGridFixed({
    required this.metrics,
    required this.crossAxisCount,
  });
  final List<
    ({IconData icon, Color color, String title, String value, String? subtitle})
  >
  metrics;
  final int crossAxisCount;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth - (crossAxisCount - 1) * 12) / crossAxisCount;
        final aspect = constraints.maxWidth < 500 ? 1.25 : 1.45;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: metrics.map((m) {
            return SizedBox(
              width: width,
              child: _MetricCard(
                icon: m.icon,
                color: m.color,
                title: m.title,
                value: m.value,
                subtitle: m.subtitle,
                width: width,
                aspect: aspect,
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.width,
    required this.aspect,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String? subtitle;
  final double width;
  final double aspect;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 22, color: color),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String formatMinutes(int minutes) {
  if (minutes <= 0) return '0 min';
  final h = minutes ~/ 60;
  final m = minutes.remainder(60);
  if (h == 0) return '$m min';
  if (m == 0) return '${h}h';
  return '${h}h ${m}m';
}

/// Shared layout for daily/weekly/monthly pages with filter + pull-to-refresh.
class ReportScaffold<T> extends ConsumerStatefulWidget {
  const ReportScaffold({
    super.key,
    required this.title,
    required this.futureProvider,
    required this.filterBuilder,
    required this.bodyBuilder,
    this.onRefresh,
    this.emptyLabel = 'No data for this period.',
    this.emptyHint = 'Try adjusting the date filter.',
  });

  final String title;
  final AutoDisposeFutureProvider<T> futureProvider;
  final Widget Function(VoidCallback? onChanged) filterBuilder;
  final Widget Function(BuildContext context, T data) bodyBuilder;
  final Future<void> Function(WidgetRef ref)? onRefresh;
  final String emptyLabel;
  final String emptyHint;

  @override
  ConsumerState<ReportScaffold<T>> createState() => _ReportScaffoldState<T>();
}

class _ReportScaffoldState<T> extends ConsumerState<ReportScaffold<T>> {
  @override
  Widget build(BuildContext context) {
    final async = ref.watch(widget.futureProvider);

    return Scaffold(
      appBar: navigationAppBar(context, title: Text(widget.title)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(widget.futureProvider);
            await widget.onRefresh?.call(ref);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              widget.filterBuilder(() {
                setState(() {});
              }),
              const SizedBox(height: 16),
              async.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: Column(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 56,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Could not load report.',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.tonal(
                        onPressed: () => ref.invalidate(widget.futureProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                data: (data) {
                  return widget.bodyBuilder(context, data);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final moneyFormat = NumberFormat.currency(symbol: '', decimalDigits: 0);

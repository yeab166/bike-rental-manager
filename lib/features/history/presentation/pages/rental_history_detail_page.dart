import 'package:flutter/material.dart';

import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/status_badge.dart';
import '../../../business_setup/domain/entities/settings_entity.dart';
import '../../../rentals/domain/entities/rental_entity.dart';
import '../providers/rental_history_providers.dart';

class RentalHistoryDetailPage extends ConsumerWidget {
  const RentalHistoryDetailPage({required this.rentalId, super.key});

  final int rentalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentalAsync = ref.watch(rentalDetailByIdProvider(rentalId));

    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('Rental Details')),
      body: rentalAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorView(
          message: 'Could not load rental details.',
          retry: () {
            ref.invalidate(rentalDetailByIdProvider(rentalId));
          },
        ),
        data: (rental) {
          if (rental == null) {
            return const _ErrorView(message: 'Rental not found.');
          }
          return _RentalDetailBody(rental: rental);
        },
      ),
    );
  }
}

class _RentalDetailBody extends ConsumerWidget {
  const _RentalDetailBody({required this.rental});
  final RentalEntity rental;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsRepo = ref.watch(settingsRepositoryProviderForHistory);
    final bikeRepo = ref.watch(bikeRepositoryForHistory);

    final settingsFuture = settingsRepo.getSettings();
    final bikeFuture = bikeRepo.getBikeById(rental.bikeId);

    return FutureBuilder<(SettingsEntity?, String?)>(
      future: Future.wait<dynamic>([settingsFuture, bikeFuture]).then(
        (values) =>
            (values[0] as SettingsEntity?, values[1]?.bikeId as String?),
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final settings = snapshot.data?.$1;
        final bikeBusinessId = snapshot.data?.$2;
        final bikeIdLabel = bikeBusinessId ?? rental.bikeId.toString();
        final currency = settings?.currency ?? 'ETB';
        final rentalUnit = settings?.rentalUnit ?? 'Hour';

        return SafeArea(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeaderCard(
                  bikeIdLabel: bikeIdLabel,
                  customerName: rental.customerName,
                  status: rental.status,
                ),
                const SizedBox(height: 16),
                _DetailsCard(
                  rental: rental,
                  bikeIdLabel: bikeIdLabel,
                  currency: currency,
                  rentalUnit: rentalUnit,
                ),
                const SizedBox(height: 16),
                if (rental.notes != null && rental.notes!.trim().isNotEmpty)
                  _NotesCard(notes: rental.notes!.trim()),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, this.retry});
  final String message;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 56,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (retry != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(onPressed: retry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.bikeIdLabel,
    required this.customerName,
    required this.status,
  });

  final String bikeIdLabel;
  final String customerName;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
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
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        customerName,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                StatusBadge(status: status),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({
    required this.rental,
    required this.bikeIdLabel,
    required this.currency,
    required this.rentalUnit,
  });

  final RentalEntity rental;
  final String bikeIdLabel;
  final String currency;
  final String rentalUnit;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('EEEE, MMM d, y');
    final timeFmt = DateFormat('HH:mm');
    final moneyFmt = NumberFormat.currency(
      symbol: '$currency ',
      decimalDigits: 2,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            _DetailRow(
              icon: Icons.pedal_bike_rounded,
              label: 'Bike ID',
              value: bikeIdLabel,
            ),
            const Divider(height: 1),
            _DetailRow(
              icon: Icons.person_outline_rounded,
              label: 'Customer Name',
              value: rental.customerName,
            ),
            const Divider(height: 1),
            _DetailRow(
              icon: Icons.event_rounded,
              label: 'Rental Date',
              value: dateFmt.format(rental.startTime.toLocal()),
            ),
            const Divider(height: 1),
            _DetailRow(
              icon: Icons.play_circle_outline_rounded,
              label: 'Start Time',
              value: timeFmt.format(rental.startTime.toLocal()),
            ),
            const Divider(height: 1),
            _DetailRow(
              icon: Icons.stop_circle_outlined,
              label: 'End Time',
              value: rental.endTime == null
                  ? '—'
                  : timeFmt.format(rental.endTime!.toLocal()),
            ),
            const Divider(height: 1),
            _DetailRow(
              icon: Icons.timer_outlined,
              label: 'Duration',
              value: _formatMinutes(rental.durationMinutes),
            ),
            const Divider(height: 1),
            _DetailRow(
              icon: Icons.price_change_outlined,
              label: 'Price / $rentalUnit',
              value: moneyFmt.format(rental.pricePerUnit),
            ),
            const Divider(height: 1),
            _DetailRow(
              icon: Icons.payments_rounded,
              label: 'Total Amount',
              value: moneyFmt.format(rental.totalAmount),
              isPrimary: true,
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Status',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(width: 12),
                  StatusBadge(status: rental.status),
                ],
              ),
            ),
          ],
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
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
    final valueStyle = isPrimary
        ? Theme.of(context).textTheme.titleMedium?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w700,
          )
        : Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value, textAlign: TextAlign.end, style: valueStyle),
          ),
        ],
      ),
    );
  }
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.notes});
  final String notes;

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
                Icon(
                  Icons.sticky_note_2_outlined,
                  size: 18,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  'Notes',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(notes, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

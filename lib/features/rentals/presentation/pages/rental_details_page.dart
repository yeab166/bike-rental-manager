import 'package:flutter/material.dart';

import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/rental_entity.dart';
import '../providers/rental_management_providers.dart';

class RentalDetailsPage extends ConsumerWidget {
  const RentalDetailsPage({required this.rentalId, super.key});

  final int rentalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(rentalManagementControllerProvider);
    final rental = state.activeRentals.firstWhere(
      (item) => item.id == rentalId,
      orElse: () => RentalEntity(
        bikeId: -1,
        customerName: '',
        startTime: DateTime.now().toUtc(),
        durationMinutes: 0,
        pricePerUnit: 0,
        totalAmount: 0,
        status: 'ACTIVE',
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    final bikeIdLabel =
        state.bikeIdLookup[rental.bikeId] ?? rental.bikeId.toString();

    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('Rental Details')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Bike ID: $bikeIdLabel',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          StatusBadge(status: rental.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Customer: ${rental.customerName}'),
                      Text('Started: ${rental.startTime.toLocal()}'),
                      Text(
                        'Price / unit: ${rental.pricePerUnit.toStringAsFixed(2)}',
                      ),
                      if (rental.notes != null &&
                          rental.notes!.trim().isNotEmpty)
                        Text('Notes: ${rental.notes}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => context.push('/rentals/$rentalId/finish'),
                icon: const Icon(Icons.done_all_rounded),
                label: const Text('Finish Rental'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

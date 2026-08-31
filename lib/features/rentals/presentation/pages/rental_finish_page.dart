import 'package:flutter/material.dart';

import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/rental_entity.dart';
import '../providers/rental_management_providers.dart';

class RentalFinishPage extends ConsumerWidget {
  const RentalFinishPage({required this.rentalId, super.key});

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
      appBar: navigationAppBar(context, title: const Text('Finish Rental')),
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
                      Text(
                        'Finish rental for $bikeIdLabel',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('Customer: ${rental.customerName}'),
                      Text('Start time: ${rental.startTime.toLocal()}'),
                      Text(
                        'Rate: ${rental.pricePerUnit.toStringAsFixed(2)} per unit',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: state.isSubmitting
                    ? null
                    : () async {
                        await ref
                            .read(rentalManagementControllerProvider.notifier)
                            .finishRental(rentalId);
                        final currentState = ref.read(
                          rentalManagementControllerProvider,
                        );
                        if (context.mounted) {
                          if (currentState.successMessage != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(currentState.successMessage!),
                              ),
                            );
                            context.pop();
                          } else if (currentState.errorMessage != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(currentState.errorMessage!),
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.error,
                              ),
                            );
                          }
                        }
                      },
                icon: const Icon(Icons.check_circle_outline),
                label: state.isSubmitting
                    ? const Text('Finishing...')
                    : const Text('Confirm Finish'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

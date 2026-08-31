import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/navigation_app_bar.dart';

import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/rental_entity.dart';
import '../providers/rental_management_providers.dart';

class RentalListPage extends ConsumerStatefulWidget {
  const RentalListPage({super.key});

  @override
  ConsumerState<RentalListPage> createState() => _RentalListPageState();
}

class _RentalListPageState extends ConsumerState<RentalListPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(rentalManagementControllerProvider.notifier)
          .loadRentalData(),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(rentalManagementControllerProvider);
    final rentals = state.filteredActiveRentals;

    return Scaffold(
      appBar: navigationAppBar(
        context,
        title: const Text('Rental Management'),
      ),
      body: SafeArea(
        child: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => ref
                          .read(rentalManagementControllerProvider.notifier)
                          .search(value),
                      decoration: const InputDecoration(
                        labelText: 'Search active rentals by Bike ID',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (state.errorMessage != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          state.errorMessage!,
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: rentals.isEmpty
                          ? const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.pedal_bike_outlined, size: 72),
                                  SizedBox(height: 12),
                                  Text('No active rentals found'),
                                  SizedBox(height: 8),
                                  Text('Start one from the new rental screen.'),
                                ],
                              ),
                            )
                          : ListView.separated(
                              itemCount: rentals.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final rental = rentals[index];
                                return RentalCard(
                                  rental: rental,
                                  bikeIdLabel:
                                      state.bikeIdLookup[rental.bikeId] ??
                                      rental.bikeId.toString(),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/rentals/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class RentalCard extends StatelessWidget {
  const RentalCard({
    required this.rental,
    required this.bikeIdLabel,
    super.key,
  });

  final RentalEntity rental;
  final String bikeIdLabel;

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
                Expanded(
                  child: Text(
                    bikeIdLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                StatusBadge(status: rental.status),
              ],
            ),
            const SizedBox(height: 8),
            Text('Customer: ${rental.customerName}'),
            Text('Started: ${rental.startTime.toLocal().toString()}'),
            Text('Price: ${rental.pricePerUnit.toStringAsFixed(2)}'),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.tonal(
                                  onPressed: () => context.push('/rentals/${rental.id}'),
                  child: const Text('Details'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => context.push('/rentals/${rental.id}/finish'),
                  child: const Text('Finish'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

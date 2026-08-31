import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/navigation_app_bar.dart';

import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/bike_entity.dart';
import '../providers/bike_management_providers.dart';

class BikeListPage extends ConsumerStatefulWidget {
  const BikeListPage({super.key});

  @override
  ConsumerState<BikeListPage> createState() => _BikeListPageState();
}

class _BikeListPageState extends ConsumerState<BikeListPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(bikeManagementControllerProvider.notifier).loadBikes(),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bikeManagementControllerProvider);
    final bikes = state.filteredBikes;

    return Scaffold(
      appBar: navigationAppBar(
        context,
        title: const Text('Bike Management'),
        actions: [
          IconButton(
            onPressed: () {
              context.push('/bikes/add');
            },
            icon: const Icon(Icons.add),
          ),
        ],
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
                      onChanged: (value) {
                        ref
                            .read(bikeManagementControllerProvider.notifier)
                            .search(value);
                      },
                      decoration: const InputDecoration(
                        labelText: 'Search by Bike ID',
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
                      child: bikes.isEmpty
                          ? const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.pedal_bike_outlined, size: 72),
                                  SizedBox(height: 12),
                                  Text('No bikes found'),
                                  SizedBox(height: 8),
                                  Text('Add your first bike to get started.'),
                                ],
                              ),
                            )
                          : ListView.separated(
                              itemCount: bikes.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final bike = bikes[index];
                                return _BikeCard(bike: bike);
                              },
                            ),
                    ),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/bikes/add'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _BikeCard extends ConsumerWidget {
  const _BikeCard({required this.bike});

  final BikeEntity bike;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                    bike.bikeId,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                StatusBadge(status: bike.availabilityStatus),
              ],
            ),
            if (bike.note != null && bike.note!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(bike.note!, style: Theme.of(context).textTheme.bodyMedium),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.tonal(
                  onPressed: () => context.push('/bikes/${bike.id}/edit'),
                  child: const Text('Edit'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () async {
                    final controller = ref.read(
                      bikeManagementControllerProvider.notifier,
                    );
                    await controller.deleteBike(bike.id!);
                    final state = ref.read(bikeManagementControllerProvider);
                    if (state.successMessage != null ||
                        state.errorMessage != null) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              state.successMessage ?? state.errorMessage ?? '',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

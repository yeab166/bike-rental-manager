import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/navigation_app_bar.dart';

import '../providers/rental_management_providers.dart';

class RentalNewPage extends ConsumerStatefulWidget {
  const RentalNewPage({super.key});

  @override
  ConsumerState<RentalNewPage> createState() => _RentalNewPageState();
}

class _RentalNewPageState extends ConsumerState<RentalNewPage> {
  final _formKey = GlobalKey<FormState>();
  final _customerNameController = TextEditingController();
  final _notesController = TextEditingController();

  int? _selectedBikeId;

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
    _customerNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(rentalManagementControllerProvider);
    final availableBikes = state.availableBikes;

    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('New Rental')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<int>(
                          initialValue: _selectedBikeId,
                          decoration: const InputDecoration(labelText: 'Bike'),
                          items: availableBikes
                              .where((bike) => bike.id != null)
                              .map((bike) {
                                return DropdownMenuItem<int>(
                                  value: bike.id,
                                  child: Text(bike.bikeId),
                                );
                              })
                              .toList(),
                          hint: state.isLoading
                              ? const Text('Loading available bikes...')
                              : availableBikes.isEmpty
                              ? const Text('No AVAILABLE bikes')
                              : null,
                          disabledHint: state.isLoading
                              ? const Text('Loading available bikes...')
                              : const Text('No AVAILABLE bikes'),
                          onChanged: state.isLoading || availableBikes.isEmpty
                              ? null
                              : (value) =>
                                    setState(() => _selectedBikeId = value),
                          validator: (value) {
                            if (value == null) {
                              return 'Please select an AVAILABLE bike.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        if (state.errorMessage != null)
                          Text(
                            state.errorMessage!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        if (state.isLoading && availableBikes.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 16),
                            child: LinearProgressIndicator(),
                          ),
                        TextFormField(
                          controller: _customerNameController,
                          decoration: const InputDecoration(
                            labelText: 'Customer Name',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Customer Name is required.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _notesController,
                          decoration: const InputDecoration(labelText: 'Notes'),
                          minLines: 3,
                          maxLines: 4,
                        ),
                        const SizedBox(height: 16),
                        if (state.settings != null)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                'Default price per ${state.settings!.rentalUnit.toLowerCase()}: ${state.settings!.defaultPrice.toStringAsFixed(2)} ${state.settings!.currency}',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (state.isSubmitting)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: CircularProgressIndicator(),
                  ),
                FilledButton.icon(
                  onPressed: state.isSubmitting ? null : _submit,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start Rental'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedBikeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose an AVAILABLE bike.')),
      );
      return;
    }

    await ref
        .read(rentalManagementControllerProvider.notifier)
        .startRental(
          bikeId: _selectedBikeId!,
          customerName: _customerNameController.text,
          notes: _notesController.text,
        );

    final currentState = ref.read(rentalManagementControllerProvider);
    if (!mounted) return;

    if (currentState.successMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(currentState.successMessage!)));
      context.pop();
      return;
    }

    if (currentState.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(currentState.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }
}

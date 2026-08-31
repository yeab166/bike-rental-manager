import 'package:flutter/material.dart';

import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/bike_entity.dart';
import '../providers/bike_management_providers.dart';

class BikeAddPage extends ConsumerStatefulWidget {
  const BikeAddPage({super.key});

  @override
  ConsumerState<BikeAddPage> createState() => _BikeAddPageState();
}

class _BikeAddPageState extends ConsumerState<BikeAddPage> {
  final _formKey = GlobalKey<FormState>();
  final _bikeIdController = TextEditingController();
  final _noteController = TextEditingController();

  String _status = 'AVAILABLE';

  @override
  void dispose() {
    _bikeIdController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bikeManagementControllerProvider);

    return Scaffold(
      appBar: navigationAppBar(context, title: const Text('Add Bike')),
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
                        TextFormField(
                          controller: _bikeIdController,
                          decoration: const InputDecoration(
                            labelText: 'Bike ID',
                            helperText:
                                'Required. No leading or trailing spaces.',
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Bike ID is required.';
                            }
                            if (value != value.trim()) {
                              return 'Bike ID cannot contain leading or trailing spaces.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _status,
                          decoration: const InputDecoration(
                            labelText: 'Availability status',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'AVAILABLE',
                              child: Text('AVAILABLE'),
                            ),
                            DropdownMenuItem(
                              value: 'RENTED',
                              child: Text('RENTED'),
                            ),
                            DropdownMenuItem(
                              value: 'MAINTENANCE',
                              child: Text('MAINTENANCE'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _status = value);
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _noteController,
                          decoration: const InputDecoration(
                            labelText: 'Note',
                            helperText: 'Optional',
                          ),
                          maxLines: 3,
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
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Create Bike'),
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

    final controller = ref.read(bikeManagementControllerProvider.notifier);
    await controller.createBike(
      BikeEntity(
        bikeId: _bikeIdController.text,
        availabilityStatus: _status,
        note: _noteController.text,
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    final currentState = ref.read(bikeManagementControllerProvider);
    if (currentState.successMessage != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(currentState.successMessage!),
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop();
      return;
    }

    if (currentState.errorMessage != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(currentState.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

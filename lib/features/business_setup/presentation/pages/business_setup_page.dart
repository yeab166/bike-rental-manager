import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/settings_entity.dart';
import '../providers/business_setup_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../../../core/widgets/navigation_app_bar.dart';

class BusinessSetupPage extends ConsumerStatefulWidget {
  const BusinessSetupPage({super.key});

  @override
  ConsumerState<BusinessSetupPage> createState() => _BusinessSetupPageState();
}

class _BusinessSetupPageState extends ConsumerState<BusinessSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _priceController = TextEditingController();

  String _currency = 'ETB';
  String _rentalUnit = 'Minute';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(businessSetupControllerProvider.notifier).loadSettings(),
    );
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(businessSetupControllerProvider);

    if (state.settings != null && _businessNameController.text.isEmpty) {
      final settings = state.settings!;
      _businessNameController.text = settings.businessName;
      _phoneController.text = settings.phoneNumber ?? '';
      _addressController.text = settings.address ?? '';
      _priceController.text = settings.defaultPrice.toString();
      _currency = settings.currency;
      _rentalUnit = settings.rentalUnit;
    }

    return Scaffold(
      appBar: navigationAppBar(
        context,
        title: const Text('Business Setup'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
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
                                'Set up your shop',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Everything stays on this device. Configure your business profile before using the app.',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _businessNameController,
                        decoration: const InputDecoration(
                          labelText: 'Business name',
                          helperText: 'Required',
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Business name is required.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'Phone number',
                          helperText: 'Optional',
                        ),
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _addressController,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          helperText: 'Optional',
                        ),
                        maxLines: 3,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _currency,
                        decoration: const InputDecoration(
                          labelText: 'Currency',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'ETB', child: Text('ETB')),
                          DropdownMenuItem(value: 'USD', child: Text('USD')),
                          DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _currency = value);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _priceController,
                        decoration: const InputDecoration(
                          labelText: 'Default price',
                          helperText: 'Must be greater than zero',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          final parsed = double.tryParse(value ?? '');
                          if (parsed == null || parsed <= 0) {
                            return 'Price must be greater than zero.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _rentalUnit,
                        decoration: const InputDecoration(
                          labelText: 'Rental unit',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Minute',
                            child: Text('Minute'),
                          ),
                          DropdownMenuItem(value: 'Hour', child: Text('Hour')),
                          DropdownMenuItem(value: 'Day', child: Text('Day')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _rentalUnit = value);
                          }
                        },
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: state.isSaving ? null : _submit,
                        icon: const Icon(Icons.save_outlined),
                        label: Text(
                          state.isSaving ? 'Saving...' : 'Save & Continue',
                        ),
                      ),
                      if (state.errorMessage != null) ...[
                        const SizedBox(height: 16),
                        FilledButton.tonal(
                          onPressed: () => _showMessage(
                            context,
                            state.errorMessage!,
                            isError: true,
                          ),
                          child: const Text('Show error'),
                        ),
                      ],
                      if (state.successMessage != null) ...[
                        const SizedBox(height: 16),
                        FilledButton.tonal(
                          onPressed: () => _showMessage(
                            context,
                            state.successMessage!,
                            isError: false,
                          ),
                          child: const Text('Show success'),
                        ),
                      ],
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

    final price = double.tryParse(_priceController.text.trim());
    if (price == null || price <= 0) {
      _showMessage(context, 'Price must be greater than zero.', isError: true);
      return;
    }

    final now = DateTime.now().toUtc();
    final settings = SettingsEntity(
      id: ref.read(businessSetupControllerProvider).settings?.id,
      businessName: _businessNameController.text.trim(),
      currency: _currency,
      rentalUnit: _rentalUnit,
      defaultPrice: price,
      phoneNumber: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      address: _addressController.text.trim().isEmpty
          ? null
          : _addressController.text.trim(),
      createdAt:
          ref.read(businessSetupControllerProvider).settings?.createdAt ?? now,
      updatedAt: now,
    );

    await ref
        .read(businessSetupControllerProvider.notifier)
        .saveSettings(settings);

    final controllerState = ref.read(businessSetupControllerProvider);
    if (controllerState.successMessage != null) {
      ref.invalidate(settingsForSettingsProvider);
      if (!mounted) return;
      context.pop();
      return;
    }

    if (controllerState.errorMessage != null) {
      if (!mounted) return;
      _showMessage(context, controllerState.errorMessage!, isError: true);
    }
  }

  void _showMessage(
    BuildContext context,
    String message, {
    required bool isError,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? Theme.of(context).colorScheme.error
              : Theme.of(context).colorScheme.primary,
        ),
      );
  }
}

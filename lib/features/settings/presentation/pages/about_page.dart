import 'package:flutter/material.dart';

import '../../../../core/widgets/navigation_app_bar.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../widgets/about_card.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: navigationAppBar(
        context,
        title: const Text('About'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) {
            final version = snapshot.data?.version ?? '1.0.0';
            final buildNumber = snapshot.data?.buildNumber ?? '1';
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  AboutCard(
                    appName: 'Bike Rental Manager',
                    version: version,
                    buildNumber: buildNumber,
                    developer: 'YEABSIRA BELETE',
                    description:
                        'Bike Rental Manager is an offline-first application designed to help bike rental businesses efficiently manage bikes, rentals, reports, exports, and backups.',
                    features: const [
                      'Business Setup',
                      'Bike Management',
                      'Rental Management',
                      'Dashboard',
                      'Rental History',
                      'Reports',
                      'PDF Export',
                      'Excel Export',
                      'Local Backup & Restore',
                    ],
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Thank you for using Bike Rental Manager.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

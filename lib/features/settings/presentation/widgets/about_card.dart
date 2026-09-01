import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutCard extends StatelessWidget {
  const AboutCard({
    super.key,
    required this.appName,
    required this.version,
    required this.buildNumber,
    required this.developer,
    required this.description,
    required this.features,
    this.githubUrl = 'https://github.com/yeab166/bike-rental-manager',
    this.linkedinUrl = 'https://www.linkedin.com/in/yeabsira-belete-39137a332/',
    this.technology = 'Flutter',
    this.applicationType = 'Offline-first / Offline Bike Rental Management',
    this.copyright = '© YEABSIRA BELETE',
  });

  final String appName;
  final String version;
  final String buildNumber;
  final String developer;
  final String description;
  final List<String> features;
  final String githubUrl;
  final String linkedinUrl;
  final String technology;
  final String applicationType;
  final String copyright;

  Future<void> _launchUrl(BuildContext context, String urlString) async {
    final uri = Uri.parse(urlString);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open link: $urlString')),
          );
        }
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link: $urlString')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.primaryContainer,
                  child: Icon(
                    Icons.pedal_bike_rounded,
                    size: 32,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appName,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text('Version: $version'),
                      Text('Developer: $developer'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(description, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 20),
            Text(
              'App Details',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            _DetailRow(label: 'Developer', value: developer),
            _DetailRow(label: 'Technology', value: technology),
            _DetailRow(label: 'Application Type', value: applicationType),
            _DetailRow(label: 'Copyright', value: copyright),
            const SizedBox(height: 16),
            Text(
              'Developer Links',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _launchUrl(context, githubUrl),
                  icon: const Icon(Icons.code_rounded, size: 18),
                  label: const Text('GitHub'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _launchUrl(context, linkedinUrl),
                  icon: const Icon(Icons.link_rounded, size: 18),
                  label: const Text('LinkedIn'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Features',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ...features.map(
              (feature) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(Icons.check_circle_outline_rounded, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text('• $feature')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Build Number: $buildNumber'),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

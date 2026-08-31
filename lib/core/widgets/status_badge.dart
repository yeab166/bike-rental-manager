import 'package:flutter/material.dart';

enum StatusBadgeType { rental, bike }

class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.status, super.key, StatusBadgeType? type})
    : _type = type ?? StatusBadgeType.rental;

  final String status;
  final StatusBadgeType _type;

  static const Set<String> _rentalStatuses = {
    'ACTIVE',
    'COMPLETED',
    'CANCELLED',
  };

  static const Set<String> _bikeStatuses = {
    'AVAILABLE',
    'RENTED',
    'MAINTENANCE',
  };

  StatusBadgeType get _resolvedType {
    final upper = status.toUpperCase();
    if (_rentalStatuses.contains(upper)) return StatusBadgeType.rental;
    if (_bikeStatuses.contains(upper)) return StatusBadgeType.bike;
    return _type;
  }

  ({Color bg, Color fg, IconData icon, String label}) _resolve(
    BuildContext context,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final upper = status.toUpperCase();
    final type = _resolvedType;

    switch (type) {
      case StatusBadgeType.rental:
        switch (upper) {
          case 'ACTIVE':
            return (
              bg: scheme.primaryContainer,
              fg: scheme.onPrimaryContainer,
              icon: Icons.play_circle_fill_rounded,
              label: 'Active',
            );
          case 'COMPLETED':
            return (
              bg: scheme.tertiaryContainer,
              fg: scheme.onTertiaryContainer,
              icon: Icons.check_circle_rounded,
              label: 'Completed',
            );
          case 'CANCELLED':
            return (
              bg: scheme.errorContainer,
              fg: scheme.onErrorContainer,
              icon: Icons.cancel_rounded,
              label: 'Cancelled',
            );
          default:
            return (
              bg: scheme.surfaceContainerHighest,
              fg: scheme.onSurfaceVariant,
              icon: Icons.help_outline_rounded,
              label: status,
            );
        }
      case StatusBadgeType.bike:
        switch (upper) {
          case 'AVAILABLE':
            return (
              bg: scheme.tertiaryContainer,
              fg: scheme.onTertiaryContainer,
              icon: Icons.pedal_bike_rounded,
              label: 'Available',
            );
          case 'RENTED':
            return (
              bg: scheme.primaryContainer,
              fg: scheme.onPrimaryContainer,
              icon: Icons.lock_rounded,
              label: 'Rented',
            );
          case 'MAINTENANCE':
            return (
              bg: Color.lerp(
                scheme.tertiaryContainer,
                scheme.secondaryContainer,
                0.5,
              )!,
              fg: scheme.onSurface,
              icon: Icons.build_rounded,
              label: 'Maintenance',
            );
          default:
            return (
              bg: scheme.surfaceContainerHighest,
              fg: scheme.onSurfaceVariant,
              icon: Icons.help_outline_rounded,
              label: status,
            );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final (:bg, :fg, :icon, :label) = _resolve(context);

    return Semantics(
      label: '$label status',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

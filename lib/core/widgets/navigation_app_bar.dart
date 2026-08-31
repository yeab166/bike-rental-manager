import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// AppBar used by navigable sections outside the Dashboard.
AppBar navigationAppBar(
  BuildContext context, {
  required Widget title,
  bool? centerTitle,
  List<Widget>? actions,
}) {
  return AppBar(
    title: title,
    centerTitle: centerTitle,
    actions: [
      ...?actions,
      IconButton(
        tooltip: 'Dashboard',
        onPressed: () => context.go('/dashboard'),
        icon: const Icon(Icons.home_outlined),
      ),
    ],
  );
}

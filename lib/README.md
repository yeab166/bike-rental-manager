# Bike Rental Manager — Flutter Source

Feature-first Clean Architecture aligned with `docs/CODING_GUIDELINES.md`.

## Structure

```text
lib/
├── app/                 # App shell: theme, routes, constants
├── core/                # Shared utilities (no feature business rules)
├── features/            # Feature modules (data / domain / presentation)
└── main.dart            # Entry point
```

## Feature Module Layout

Each feature under `features/<name>/` contains:

```text
data/
  datasource/
  models/
  repositories/
domain/
  entities/
  repositories/
  usecases/
presentation/
  providers/
  pages/
  widgets/
```

## Dependency Rule

```text
presentation → domain ← data
```

Widgets and providers must not access SQLite directly.

## Current Status

Milestone 1 complete: architecture scaffold only. See each feature's `README.md` for scope and milestone mapping.

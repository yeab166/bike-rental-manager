# Reports Feature

## Purpose

Daily, weekly, and monthly operational reports plus bike statistics from local completed rentals.

## Milestone

Feature Roadmap **Milestone 8 — Reports**

## Requirements

- `docs/PROJECT_REQUIREMENTS.md` §5.8–5.11
- `docs/USER_FLOW.md` — Reports
- `docs/UI_DESIGN.md` — Reports
- `docs/DATABASE_SCHEMA.md` — derived aggregates from `rentals`

## Layer Responsibilities

| Layer | Responsibility |
|---|---|
| `domain/` | Report aggregation use cases, period models |
| `data/` | SQLite aggregation queries |
| `presentation/` | Reports UI, period selectors, Riverpod providers |

## Status

Architecture placeholder only. Implementation pending Milestone 8.

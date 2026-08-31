# Bikes Feature

## Purpose

Bike inventory management: add, edit, list, filter, search entry points, and soft deactivate bikes with unique Bike IDs.

## Milestone

Feature Roadmap **Milestone 4 — Bike Management**

## Requirements

- `docs/PROJECT_REQUIREMENTS.md` §5.2 Bike Management
- `docs/USER_FLOW.md` — Add / Edit / Delete Bike
- `docs/UI_DESIGN.md` — Bike Management
- `docs/DATABASE_SCHEMA.md` — `bikes`, `bike_types`, lookup tables

## Layer Responsibilities

| Layer | Responsibility |
|---|---|
| `domain/` | Bike entity, repository contract, CRUD/deactivate use cases |
| `data/` | SQLite persistence and Bike ID uniqueness enforcement |
| `presentation/` | Bike list, forms, detail UI, Riverpod providers |

## Status

Architecture placeholder only. Implementation pending Milestone 4.

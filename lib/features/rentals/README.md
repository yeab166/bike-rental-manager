# Rentals Feature

## Purpose

Core counter workflows: start rental, finish rental, active rental list, and search by Bike ID.

## Milestone

Feature Roadmap **Milestone 5 — Rental Management**

## Requirements

- `docs/PROJECT_REQUIREMENTS.md` §5.3–5.6
- `docs/USER_FLOW.md` — Start / Finish / Search / Active Rentals
- `docs/UI_DESIGN.md` — New Rental, Finish Rental, Search, Active Rentals
- `docs/DATABASE_SCHEMA.md` — `rentals`, `customers`, integrity rules

## Layer Responsibilities

| Layer | Responsibility |
|---|---|
| `domain/` | Rental entity, start/finish use cases, business invariants |
| `data/` | Transactional SQLite operations (start/finish rental) |
| `presentation/` | Rental UI flows and Riverpod providers |

## Status

Architecture placeholder only. Implementation pending Milestone 5.

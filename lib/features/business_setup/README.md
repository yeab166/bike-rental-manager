# Business Setup Feature

## Purpose

First-launch shop profile and editable business settings (name, contact, currency, locale/timezone, default rate unit).

## Milestone

Feature Roadmap **Milestone 3 — Business Setup**

## Requirements

- `docs/PROJECT_REQUIREMENTS.md` §5.1 Business Setup
- `docs/USER_FLOW.md` — Business Setup, Settings
- `docs/UI_DESIGN.md` — Business Setup, Settings
- `docs/DATABASE_SCHEMA.md` — `business_settings` table

## Layer Responsibilities

| Layer | Responsibility |
|---|---|
| `domain/` | Business settings entity, repository contract, save/load use cases |
| `data/` | SQLite persistence for `business_settings` |
| `presentation/` | Setup and settings UI, Riverpod providers |

## Status

Architecture placeholder only. Implementation pending Milestone 3.

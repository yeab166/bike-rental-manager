# Backup Feature

## Purpose

Create local backups and restore shop data with overwrite confirmation and schema compatibility checks.

## Milestone

Feature Roadmap **Milestone 10 — Backup**

## Requirements

- `docs/PROJECT_REQUIREMENTS.md` §5.14–5.15
- `docs/USER_FLOW.md` — Backup / Restore
- `docs/UI_DESIGN.md` — Backup / Restore
- `docs/DATABASE_SCHEMA.md` — `backup_records`, restore policy

## Layer Responsibilities

| Layer | Responsibility |
|---|---|
| `domain/` | Backup/restore use cases, compatibility validation |
| `data/` | File IO, database copy, `backup_records` persistence |
| `presentation/` | Backup/restore UI, Riverpod providers |

## Status

Architecture placeholder only. Implementation pending Milestone 10.

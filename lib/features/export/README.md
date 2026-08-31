# Export Feature

## Purpose

Generate local PDF and Excel exports of reports and records without internet.

## Milestone

Feature Roadmap **Milestone 9 — Export**

## Requirements

- `docs/PROJECT_REQUIREMENTS.md` §5.12–5.13
- `docs/USER_FLOW.md` — Export
- `docs/UI_DESIGN.md` — Reports export actions

## Layer Responsibilities

| Layer | Responsibility |
|---|---|
| `domain/` | Export use cases, export format contracts |
| `data/` | File generation services, optional `export_records` metadata |
| `presentation/` | Export format selection UI, Riverpod providers |

## Status

Architecture placeholder only. Export packages will be added in Milestone 9.

# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**Tawag-Tugon** is an offline-first Android speed dialer for emergency numbers (Flutter app in `tawag_tugon_app/`) plus a small multi-tenant FastAPI backend that serves the contact list. News/newsletters and the scraper were removed on 2026-12-02; it is a speed dialer only.

## Commands

```bash
# Install/sync dependencies
uv sync

# Run development server (auto-reloads on change)
uv run uvicorn app.main:app --reload

# Seed the Quezon City tenant into the local SQLite database
uv run python seed_qc.py
```

The API runs at `http://localhost:8000` with interactive docs at `/docs` and `/redoc`.

## Architecture

### Tech Stack
- **FastAPI** with fully async handlers
- **SQLModel** (SQLAlchemy + Pydantic) for ORM and schema validation
- **SQLite** (local dev, via `aiosqlite`) / **PostgreSQL** (prod, via `asyncpg`)
- **uv** for dependency and environment management
- **JWT** (python-jose) + **bcrypt** (passlib) for authentication

### App Structure (`app/`)

| Path | Purpose |
|---|---|
| `main.py` | FastAPI app init, CORS middleware, startup `init_db()` call |
| `core/config.py` | Pydantic `Settings` loaded from `.env` (`DATABASE_URL`, `SECRET_KEY`, etc.) |
| `core/security.py` | JWT creation (`create_access_token`), password hashing/verification |
| `api/deps.py` | FastAPI dependencies: `get_current_user` (JWT→User), `get_current_tenant` (slug→Tenant) |
| `api/v1/router.py` | Mounts `/lgu` and `/public` sub-routers |
| `api/v1/lgu.py` | Auth-protected admin endpoints (login, contacts, tenant) |
| `api/v1/public.py` | Unauthenticated mobile endpoint (`/{tenant_slug}/manifest`) |
| `db/session.py` | Async engine creation; auto-rewrites `sqlite://` → `sqlite+aiosqlite://` and `postgresql://` → `postgresql+asyncpg://` |
| `models/base.py` | `Base` class = `IDMixin` (int PK) + `TimeStampMixin` (created_at, updated_at) |
| `models/` | SQLModel table classes: `Tenant`, `Contact`, `User` |

### API Routes

```
GET  /health                              # Health check
POST /api/v1/lgu/login                    # Auth: returns JWT
GET  /api/v1/lgu/contacts                 # Admin: list contacts for current user's tenant
POST /api/v1/lgu/contacts                 # Admin: create contact
PUT  /api/v1/lgu/tenant                   # Admin: update tenant profile
GET  /api/v1/public/{tenant_slug}/manifest # Mobile: offline-sync payload (tenant + contacts)
```

### Multi-Tenancy

Every data model (`Contact`, `User`) has a `tenant_id` FK referencing `Tenant`. **All queries must be scoped by `tenant_id`** — this is the only data isolation mechanism (Shared Database, Shared Schema). The `get_current_user` dependency provides `current_user.tenant_id` for scoping in LGU endpoints.

### Database Configuration

The `DATABASE_URL` setting drives everything. `db/session.py` transparently translates the scheme prefix to its async driver at startup. For local dev, the default SQLite file `tawag_tugon.db` is created automatically on first run via `init_db()`.

### Environment Variables (`.env`)

```
DATABASE_URL=sqlite:///./tawag_tugon.db   # or postgresql://user:pass@host/db
SECRET_KEY=change-me-in-production
ACCESS_TOKEN_EXPIRE_MINUTES=30
```

### Contact Model Fields of Note

- `phone_number`: the trunkline or direct number only, e.g. `(02) 8988-4242`. Never put the local in here.
- `extension`: PBX local behind a trunkline, e.g. `8038`. The app dials `0289884242,,8038`: Android waits one ~3 s pause per comma after the PBX answers, then sends the local as DTMF. Only works where the trunkline has an auto-attendant. Logic and tests: `tawag_tugon_app/lib/dialer.dart`, `test/widget_test.dart`.
- `ext_pauses`: commas before the local (default 2). `0` uses `;` instead, so the dialer shows a button to send the local by hand.
- `priority`: Integer; higher = shown first in the mobile emergency directory
- `category`: String label (e.g., `Police`, `Fire`, `Medical`, `Barangay`)

### Mobile app data

The APK ships its contacts in `tawag_tugon_app/lib/seed_data.dart`. The sync button points at a LAN IP (`lib/env.dart`), so for community users the bundled list *is* the data. After changing `seed_data.dart`, bump `_dbVersion` in `lib/db_helper.dart` or installed phones keep the old list. Adding columns to `Contact` needs a fresh `tawag_tugon.db` locally (`init_db()` only creates missing tables).

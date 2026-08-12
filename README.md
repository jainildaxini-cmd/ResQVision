# ResQVision — Database Implementation Plan ✅ COMPLETE

## Background

ResQVision is an AI-powered disaster decision-support platform focused on urban flood analysis for the SIH MVP. This plan covers the complete database build from scratch.

## Inspection Result

**Repository state: completely empty (greenfield).**

- No Supabase configuration found
- No existing migrations
- No backend code
- No `.env` files
- No SQL files
- No FastAPI models

All tables, views, functions, RLS policies, seed data, and documentation will be created fresh.

---

## User Review Required

> [!IMPORTANT]
> **Project root location**: I will create the project at `C:\Users\Jainil Daxini\.gemini\antigravity\scratch\resqvision`. Please confirm this is acceptable, or tell me where your ResQVision repository lives.

> [!IMPORTANT]
> **Supabase project**: The migrations will be structured for use with the Supabase CLI (`supabase db push` or `supabase migration up`). You will need a Supabase project URL and anon/service-role keys to run them. These will be documented in `.env.example` — **never in source code**.

> [!WARNING]
> **PostGIS**: PostGIS must be enabled on your Supabase project (`CREATE EXTENSION IF NOT EXISTS postgis` is included in migration 001). Supabase hosted projects support this — just ensure it is enabled in the Supabase dashboard under Database → Extensions.

> [!NOTE]
> **Seed data**: The seed data uses a simulated urban flood event in **Mumbai, India** (Bandra–Kurla Complex area) with fabricated zone names and coordinates. All data is clearly labeled as simulated / for SIH demo purposes only.

---

## Open Questions

> [!IMPORTANT]
> **Where is your ResQVision repo?** If you already have a Git repository (even empty), tell me its path and I'll place all files there. Otherwise I'll create `scratch/resqvision/`.

> [!IMPORTANT]
> **FastAPI backend**: Does your FastAPI backend already exist at a known path? If yes, I'll create SQLAlchemy/Pydantic models there. If no, I'll create a `backend/` scaffold with the models only (no server boilerplate) so you can plug them in later.

> [!NOTE]
> **Auth provider**: RLS policies will be written for Supabase Auth (JWT-based). If you are using a custom auth provider, let me know and I'll adjust the `auth.uid()` references.

---

## Proposed Changes

### Phase Structure

| File | Purpose |
|---|---|
| `supabase/migrations/001_extensions.sql` | Enable postgis, uuid-ossp, pgcrypto |
| `supabase/migrations/002_events_and_areas.sql` | `events`, `study_areas` tables |
| `supabase/migrations/003_zones_and_features.sql` | `zones`, `zone_features` tables |
| `supabase/migrations/004_facilities.sql` | `facilities`, `zone_facility_access` |
| `supabase/migrations/005_satellite_and_detection.sql` | `satellite_imagery`, `model_versions`, `affected_area_detections` |
| `supabase/migrations/006_scores_and_priorities.sql` | `vulnerability_scores`, `rescue_priorities` |
| `supabase/migrations/007_connectivity_and_evidence.sql` | `connectivity_status`, `evidence`, `predictions` |
| `supabase/migrations/008_reports_and_audit.sql` | `zone_reports`, `generated_reports`, `audit_logs`, `human_overrides` |
| `supabase/migrations/009_indexes.sql` | All B-tree and GIST indexes |
| `supabase/migrations/010_views.sql` | 5 views |
| `supabase/migrations/011_functions.sql` | 4 SQL functions |
| `supabase/migrations/012_rls.sql` | Row Level Security policies |
| `supabase/migrations/013_seed_data.sql` | Dev/demo seed data |
| `supabase/config.toml` | Supabase CLI config |
| `.env.example` | Environment variable template |
| `backend/db/models.py` | SQLAlchemy models (FastAPI) |
| `backend/db/schemas.py` | Pydantic schemas (FastAPI) |
| `backend/db/session.py` | Database session factory |
| `DATABASE_README.md` | Full documentation |
| `DATABASE_DIAGRAM.md` | Mermaid ER diagram |
| `tests/test_queries.sql` | 15 validation test queries |

---

### Migration 001 — Extensions
- `uuid-ossp` → `gen_random_uuid()` for UUID PKs
- `postgis` → geometry columns, GIST indexes, spatial functions
- `pgcrypto` → future encryption support

### Migration 002 — Events and Study Areas
#### [NEW] events
- UUID PK with `gen_random_uuid()`
- `disaster_type` CHECK: `('urban_flood','earthquake','cyclone','wildfire','landslide')`
- `status` CHECK: `('active','resolved','monitoring','closed')`
- Timestamps: `created_at`, `updated_at` default `NOW()`

#### [NEW] study_areas
- FK → events(id) ON DELETE RESTRICT
- `GEOMETRY(POLYGON, 4326)` — GIST indexed
- `area_sq_km` computed at insert, stored for fast queries

### Migration 003 — Zones and Features
#### [NEW] zones
- FK → events(id), study_areas(id)
- `GEOMETRY(POLYGON, 4326)` — GIST indexed
- `UNIQUE(event_id, zone_code)` constraint

#### [NEW] zone_features
- FK → zones(id) ON DELETE CASCADE
- Score fields: `CHECK (field BETWEEN 0 AND 100)` where applicable
- `data_completeness_score` tracks how many of the 9 indicators have data

### Migration 004 — Facilities
#### [NEW] facilities
- `facility_type` CHECK: `('hospital','shelter','fire_station','police_station','emergency_center','other')`
- `GEOMETRY(POINT, 4326)` — GIST indexed
- `status` CHECK: `('operational','damaged','closed','unknown')`

#### [NEW] zone_facility_access
- FK → zones(id) ON DELETE CASCADE, facilities(id) ON DELETE CASCADE
- `UNIQUE(zone_id, facility_id)` to prevent duplicates
- `accessibility_score` CHECK `BETWEEN 0 AND 100`

### Migration 005 — Satellite and Detection
#### [NEW] satellite_imagery
- No large files stored — only `file_url`, `thumbnail_url` (references to object storage)
- `processing_status` CHECK: `('pending','processing','complete','failed')`

#### [NEW] model_versions
- Referenced by all AI-generated results
- `metrics JSONB` — flexible for different model types

#### [NEW] affected_area_detections
- FK → satellite_imagery, model_versions
- `GEOMETRY(MULTIPOLYGON, 4326)` — GIST indexed
- `confidence_score CHECK BETWEEN 0 AND 1`

### Migration 006 — Scores and Priorities
#### [NEW] vulnerability_scores
- FK → zones(id) ON DELETE CASCADE, model_versions(id)
- All component scores CHECK `BETWEEN 0 AND 100`
- `vulnerability_score` CHECK `BETWEEN 0 AND 100`
- `confidence_score` CHECK `BETWEEN 0 AND 1`
- Stores full reasoning breakdown (components stored separately)

#### [NEW] rescue_priorities
- FK → events, zones, vulnerability_scores
- `priority_level` CHECK: `('critical','high','medium','low')`
- `silent_high_risk BOOLEAN` — zones where hazard is high but communication is absent
- `recommended_action TEXT` — human-readable suggestion (NOT an autonomous command)
- `confidence_score` CHECK `BETWEEN 0 AND 1`

### Migration 007 — Connectivity, Evidence, Predictions
#### [NEW] connectivity_status
- `connectivity_score` CHECK `BETWEEN 0 AND 100`
- `confidence_score` CHECK `BETWEEN 0 AND 1`
- Represents communication absence as data signal, not proof of entrapment

#### [NEW] evidence
- `evidence_type` CHECK enum
- `geometry GEOMETRY(GEOMETRY, 4326)` — allows any geometry type
- `confidence_score` CHECK `BETWEEN 0 AND 1`

#### [NEW] predictions
- Optional — rest of system works without prediction records
- `prediction_status` CHECK: `('pending','complete','failed','expired')`
- `confidence_score` CHECK `BETWEEN 0 AND 1`

### Migration 008 — Reports and Audit
#### [NEW] zone_reports
- No personal information stored
- `source_type` CHECK enum
- `verified BOOLEAN`

#### [NEW] generated_reports
- File references only — no blobs

#### [NEW] audit_logs
- Append-only — no UPDATE/DELETE via RLS
- `old_data`, `new_data` JSONB for change tracking

#### [NEW] human_overrides
- `reason NOT NULL` — mandatory justification
- Required for human-in-the-loop operation

### Migration 009 — Indexes
All indexes listed with rationale:
- B-tree on `events.disaster_type`, `events.status`, `events.start_time`
- B-tree on FK columns for JOIN performance
- B-tree on `vulnerability_scores.vulnerability_score` (ORDER BY queries)
- B-tree on `rescue_priorities.priority_rank`, `priority_level`
- GIST on all geometry columns
- Composite index on `rescue_priorities(event_id, priority_rank)`

### Migration 010 — Views
1. `zone_risk_overview` — joined view of zone + features + score + priority
2. `top_rescue_priorities` — top priority zones per event
3. `silent_high_risk_zones` — high hazard, high population, low connectivity (labeled as "limited communication data")
4. `zone_evidence_summary` — evidence per zone
5. `facility_access_summary` — zone + facility distances

### Migration 011 — Functions
1. `get_top_rescue_priorities(event_uuid UUID)` → TABLE
2. `get_zone_risk_overview(zone_uuid UUID)` → TABLE
3. `get_silent_high_risk_zones(event_uuid UUID)` → TABLE
4. `get_zone_evidence(zone_uuid UUID)` → TABLE

All functions: `SECURITY DEFINER`, `STABLE`, with fixed return structures.

### Migration 012 — RLS
**Strategy:**

| Table | Authenticated read | Backend write | Admin |
|---|---|---|---|
| events | ✅ | ✅ (service role) | ✅ |
| zones, zone_features | ✅ | ✅ (service role) | ✅ |
| facilities | ✅ | ✅ (service role) | ✅ |
| vulnerability_scores | ✅ read-only | ❌ frontend | ✅ |
| rescue_priorities | ✅ read-only | ❌ frontend | ✅ |
| model_versions | ✅ read-only | ❌ frontend | ✅ |
| affected_area_detections | ✅ read-only | ❌ frontend | ✅ |
| human_overrides | ✅ read-own | ✅ own writes | ✅ |
| audit_logs | ❌ (admin only) | ✅ insert-only | ✅ |

RLS will use `auth.role()` and `auth.uid()`. Placeholder policies documented where auth model is not yet implemented.

### Migration 013 — Seed Data
**Event:** "Mumbai Flood 2024 — SIH Demo" (simulated, clearly labeled)
**Area:** Bandra–Kurla Complex, Mumbai (approximate coordinates)
**Zones:** 7 zones with varied risk profiles
**Facilities:** 3 hospitals, 3 shelters
**Imagery:** 2 satellite records (references only)
**Detections:** 1 affected area detection
**Scores:** Full vulnerability scores for all zones
**Priorities:** Full rescue priority ranking
**Override:** 1 human override example
**Evidence:** 5 evidence records

---

## Verification Plan

### Automated Checks
- `ST_IsValid(geometry)` on all polygon/multipolygon geometries
- CHECK constraint violations tested with out-of-range inserts
- FK integrity tested with orphan insert attempts
- UNIQUE constraint tested with duplicate inserts

### Manual Verification
- Run `supabase db push` against a test Supabase project
- Verify PostGIS extension enabled
- Run all 15 test queries in `tests/test_queries.sql`
- Verify RLS blocks unauthorized writes
- Verify views return expected columns

---

## Assumptions

1. Project root: `C:\Users\Jainil Daxini\.gemini\antigravity\scratch\resqvision`
2. Supabase CLI migration format (timestamped or sequential — I'll use sequential with `YYYYMMDDHHMMSS_` prefix format which Supabase CLI expects)
3. FastAPI backend does not yet exist — I'll create model stubs only
4. Auth uses Supabase Auth (JWT)
5. Seed data uses Mumbai coordinates (simulated, SIH demo)
6. No real personal data anywhere

# ResQVision — Database README

## Architecture Overview

ResQVision uses **Supabase PostgreSQL** with **PostGIS** as its database layer. The database stores the outputs of the AI decision-support pipeline and exposes them to a **FastAPI** backend via SQLAlchemy. The frontend reads data through the FastAPI backend — **never directly from the database with write permissions**.

---

## Data Flow

```
Satellite Imagery (metadata + object-storage ref)
        ↓
Affected Area Detection (AI — model_versions referenced)
        ↓
Study Areas → Zones
        ↓
Zone Features (hazard, population, accessibility, connectivity)
        ↓
Vulnerability Scores (AI-computed, component breakdown stored)
        ↓
Rescue Priorities (AI-ranked — decision-support, NOT autonomous commands)
        ↓
Human Verification / Human Overrides
        ↓
Reports → Dashboard
```

Supporting systems run in parallel:
- **Facilities** (hospitals, shelters) with spatial access metrics
- **Connectivity Status** (communication data per zone)
- **Evidence** (supporting records for transparency)
- **Predictions** (optional future-risk forecasts)
- **Audit Logs** (append-only change tracking)

---

## Tables (18 total)

| Table | Purpose | AI-Generated? |
|---|---|---|
| `events` | Top-level disaster event | No |
| `study_areas` | Geographic analysis boundary | No |
| `zones` | Sub-areas for independent scoring | No |
| `zone_features` | Feature vector per zone (scores 0–100) | Yes (pipeline) |
| `facilities` | Hospitals, shelters, emergency centers | No |
| `zone_facility_access` | Pre-computed access metrics zone↔facility | Yes (routing) |
| `satellite_imagery` | Satellite image metadata + file refs | No (metadata only) |
| `model_versions` | AI model registry | No |
| `affected_area_detections` | AI-detected flood polygons | **Yes** |
| `vulnerability_scores` | AI vulnerability scores (components + aggregate) | **Yes** |
| `rescue_priorities` | AI-ranked rescue priority per zone | **Yes** |
| `connectivity_status` | Communication/reporting availability | Semi-automated |
| `evidence` | Supporting evidence for zone assessments | Mixed |
| `predictions` | Optional future-risk forecasts | **Yes** |
| `zone_reports` | Field observations and reports | User-submitted |
| `generated_reports` | System-generated documents | Yes (file refs) |
| `audit_logs` | Append-only audit trail | System |
| `human_overrides` | Authorized corrections to AI priorities | Human |

---

## PostGIS Usage

| Table | Column | Geometry Type | SRID |
|---|---|---|---|
| `study_areas` | `geometry` | POLYGON | 4326 |
| `zones` | `geometry` | POLYGON | 4326 |
| `facilities` | `geometry` | POINT | 4326 |
| `affected_area_detections` | `affected_area_geometry` | MULTIPOLYGON | 4326 |
| `evidence` | `geometry` | GEOMETRY (any) | 4326 |
| `zone_reports` | `location` | POINT | 4326 |

All coordinates use **WGS84 (EPSG:4326)**. For distance calculations in meters, use `ST_Transform(geom, 3857)` to project to Web Mercator.

### Common Spatial Queries

```sql
-- Find zones within 2km of a hospital
SELECT z.zone_code, ST_Distance(
    ST_Transform(z.geometry, 3857),
    ST_Transform(f.geometry, 3857)
) / 1000 AS dist_km
FROM zones z, facilities f
WHERE f.facility_type = 'hospital'
  AND ST_DWithin(
    ST_Transform(z.geometry, 3857),
    ST_Transform(f.geometry, 3857),
    2000
  );

-- Find zones overlapping the detected flood area
SELECT z.zone_code
FROM zones z
JOIN affected_area_detections d ON ST_Intersects(z.geometry, d.affected_area_geometry)
WHERE d.event_id = 'your-event-id';

-- Check if a point is inside a zone
SELECT zone_code FROM zones
WHERE ST_Contains(geometry, ST_GeomFromText('POINT(72.87 19.05)', 4326));
```

---

## Security Model

### Principles

1. **Frontend = read-only** (via authenticated JWT, limited by RLS)
2. **Backend writes via service_role** (FastAPI with `SUPABASE_SERVICE_ROLE_KEY`, server-side only)
3. **AI results are immutable** to frontend users — corrections go through `human_overrides`
4. **Audit logs are append-only** — no UPDATE or DELETE
5. **No personal information** stored anywhere in the schema

### RLS Policy Summary

| Table | anon | authenticated | service_role |
|---|---|---|---|
| events | ❌ | SELECT | ALL |
| zones, zone_features | ❌ | SELECT | ALL |
| facilities, zone_facility_access | ❌ | SELECT | ALL |
| satellite_imagery | ❌ | SELECT | ALL |
| **model_versions** | ❌ | SELECT only | ALL |
| **affected_area_detections** | ❌ | SELECT only | ALL |
| **vulnerability_scores** | ❌ | SELECT only | ALL |
| **rescue_priorities** | ❌ | SELECT only | ALL |
| connectivity_status, evidence | ❌ | SELECT | ALL |
| predictions, generated_reports | ❌ | SELECT | ALL |
| zone_reports | ❌ | SELECT + INSERT | ALL |
| audit_logs | ❌ | INSERT (own) only | ALL |
| human_overrides | ❌ | SELECT + INSERT (own) | ALL |

> [!IMPORTANT]
> The `SUPABASE_SERVICE_ROLE_KEY` bypasses RLS entirely. It must ONLY be stored on the backend server. Never include it in frontend code, mobile apps, or `.env` files committed to Git.

> [!WARNING]
> The `authenticated` role uses Supabase Auth JWT tokens. A user must be logged in to access any data. Unauthenticated (anon) access is blocked on all tables.

---

## Views (5)

| View | Purpose |
|---|---|
| `zone_risk_overview` | Complete risk profile per zone (features + score + priority) |
| `top_rescue_priorities` | Highest-priority zones for active events |
| `silent_high_risk_zones` | High hazard + limited communication data zones |
| `zone_evidence_summary` | Evidence records per zone |
| `facility_access_summary` | Zone-to-facility access distances |

---

## SQL Functions (4)

All functions use `SECURITY INVOKER` — they run with the caller's permissions and respect RLS.

| Function | Returns | API Endpoint |
|---|---|---|
| `get_top_rescue_priorities(event_uuid)` | TABLE | `GET /events/{id}/priorities` |
| `get_zone_risk_overview(zone_uuid)` | TABLE | `GET /zones/{id}` |
| `get_silent_high_risk_zones(event_uuid)` | TABLE | `GET /events/{id}/silent-zones` |
| `get_zone_evidence(zone_uuid)` | TABLE | `GET /zones/{id}/evidence` |

---

## Migration Process

### Prerequisites
1. [Install Supabase CLI](https://supabase.com/docs/guides/cli/getting-started)
2. Create a Supabase project at [supabase.com](https://supabase.com)
3. Enable PostGIS extension in Dashboard → Database → Extensions

### Running Migrations

```bash
# 1. Link to your Supabase project
supabase link --project-ref your-project-ref

# 2. Run all migrations in order
supabase db push

# OR run manually in the Supabase SQL Editor:
# Paste each migration file in order (001 → 013)
```

### Migration Order

```
001_extensions.sql          ← Run first (PostGIS dependency)
002_events_and_areas.sql
003_zones_and_features.sql
004_facilities.sql
005_satellite_and_detection.sql
006_scores_and_priorities.sql
007_connectivity_and_evidence.sql
008_reports_and_audit.sql
009_indexes.sql
010_views.sql
011_functions.sql
012_rls.sql
013_seed_data.sql           ← Run last (seed depends on all tables)
```

> [!IMPORTANT]
> Run `001_extensions.sql` first. PostGIS must be enabled before any geometry column can be created.

---

## Seed Data Process

The seed data is in `013_seed_data.sql`. It contains:
- 1 simulated urban flood event (Mumbai BKC area)
- 1 study area (14.5 sq km)
- 7 zones (Z001–Z007)
- 3 hospitals + 3 shelters
- 2 satellite imagery records
- 1 affected area detection
- 1 AI model version
- Full vulnerability scores + rescue priorities
- Connectivity status per zone
- 5 evidence records
- 3 zone reports
- 1 generated report reference
- 1 human override example
- 3 predictions

> [!WARNING]
> **ALL SEED DATA IS SIMULATED.** Population figures, coordinates, risk scores, and all other values are fabricated for SIH 2024 demo purposes only. Do NOT use for real emergency operations.

### Reset Seed Data

```sql
-- Run in Supabase SQL Editor (development only):
-- tests/seed_data_reset.sql
-- Then re-run: supabase/migrations/013_seed_data.sql
```

---

## FastAPI Integration

### Connection Setup

```python
# backend/db/session.py handles the connection
# Set DATABASE_URL in your .env file

# FastAPI dependency injection:
from backend.db import get_db, Event
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

@router.get("/events")
async def list_events(db: AsyncSession = Depends(get_db)):
    result = await db.execute(select(Event).where(Event.status == "active"))
    return result.scalars().all()
```

### Calling SQL Functions

```python
from sqlalchemy import text

async def get_priorities(event_id: str, db: AsyncSession):
    result = await db.execute(
        text("SELECT * FROM get_top_rescue_priorities(:event_id)"),
        {"event_id": event_id}
    )
    return result.mappings().all()
```

### Geometry Handling

```python
from geoalchemy2.shape import to_shape
from shapely.geometry import mapping

# Convert WKB geometry to GeoJSON dict
def geometry_to_geojson(wkb_element):
    if wkb_element is None:
        return None
    shape = to_shape(wkb_element)
    return mapping(shape)
```

---

## Supported FastAPI Endpoints (planned)

```
GET /events                      — List all events
GET /events/{event_id}           — Event details
GET /events/{event_id}/zones     — Zones for an event
GET /events/{event_id}/priorities — Rescue priorities (ordered by rank)
GET /events/{event_id}/silent-zones — Silent high-risk zones
GET /zones/{zone_id}             — Full zone risk overview
GET /zones/{zone_id}/evidence    — Zone evidence records
GET /facilities                  — List facilities (filter by type)
GET /facilities/{facility_id}    — Facility details
POST /reports                    — Submit field report (authenticated)
POST /overrides                  — Submit human override (operator role)
```

---

## Environment Variables Required

| Variable | Purpose | Where to find |
|---|---|---|
| `DATABASE_URL` | SQLAlchemy async connection string | Supabase → Project Settings → Database |
| `SUPABASE_URL` | Supabase project URL | Supabase → Project Settings → API |
| `SUPABASE_ANON_KEY` | Public anon key (safe for frontend read) | Supabase → API Settings |
| `SUPABASE_SERVICE_ROLE_KEY` | Backend write key (**server only**) | Supabase → API Settings |
| `ENVIRONMENT` | `development` or `production` | Set manually |
| `SECRET_KEY` | FastAPI JWT secret | Generate randomly |

Copy `.env.example` to `.env` and fill in values. Never commit `.env`.

---

## Supabase Storage Buckets

Create these in **Dashboard → Storage → New Bucket**:

| Bucket | Access | Purpose |
|---|---|---|
| `satellite-data` | **Private** | Satellite image files and thumbnails |
| `model-artifacts` | **Private** | ML model files |
| `generated-reports` | **Private** | Situation report PDFs |

> [!CAUTION]
> Do NOT make any of these buckets public. Files should be accessed via signed URLs generated by the backend.

---

## Simulated vs Real Data

| Data Type | Status |
|---|---|
| Event (Mumbai BKC flood) | **SIMULATED** |
| Zone geometries | **SIMULATED** (approximate BKC coordinates) |
| Population figures | **SIMULATED** (not from census data) |
| Vulnerability scores | **SIMULATED** (illustrative weights, not scientifically validated) |
| Rescue priorities | **SIMULATED** (demo ranking only) |
| Satellite file references | **SIMULATED** (files do not exist) |
| Hospital/shelter locations | **SIMULATED** (fictional facilities) |
| Human override | **SIMULATED** (demo workflow) |

---

## Values Requiring Human Verification

Before any AI-generated output is used operationally:

1. `vulnerability_scores.vulnerability_score` — Component weights are illustrative
2. `rescue_priorities.priority_level` — AI ranking, not a rescue command
3. `rescue_priorities.silent_high_risk` — Indicates limited communication DATA, not confirmed entrapment
4. `affected_area_detections.confidence_score` — Model confidence, not ground truth
5. `predictions.predicted_risk_score` — Future projection, inherently uncertain

**Human responders must independently verify conditions before acting on any AI output.**

---

## Local Development with Supabase CLI

```bash
# Install Supabase CLI
npm install -g supabase

# Initialize (if not already done)
supabase init

# Start local Supabase stack
supabase start

# Apply all migrations locally
supabase db push

# Seed data
# In Supabase Studio (localhost:54323), run migration 013

# Check status
supabase status

# Stop local stack
supabase stop
```

---

## Known Limitations (MVP)

1. **Role-based access control** not yet implemented — future `user_roles` table needed
2. **Predictions** are illustrative — no real forecast model integrated
3. **Satellite file references** are placeholders — real STAC/COG integration needed
4. **Routing analysis** for `zone_facility_access` is manually seeded — needs routing engine (OSRM/Valhalla)
5. **Vulnerability weights** are unvalidated — require expert review before operational deployment
6. **Auth model** assumes Supabase Auth JWT — custom auth providers need RLS policy updates

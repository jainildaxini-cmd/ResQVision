# ResQVision — Backend Data & Integration Handoff

> **Target Audience:** Frontend Developers & AI/ML Engineers  
> **Version:** 0.1.0  
> **Backend Base URL:** `http://localhost:8000/api/v1`  
> **Interactive Swagger Specs:** `http://localhost:8000/docs`  
> **Constraint:** All AI outputs in ResQVision are decision-SUPPORT tools — not autonomous commands.

---

## 1. Database Structure & Classification

The ResQVision backend utilizes a PostgreSQL + PostGIS database containing **18 relational tables**, fully protected by Row Level Security (RLS) policies.

| Table Name | Category | Primary Purpose | Key Columns | Relationships |
|---|---|---|---|---|
| `events` | Source Data | Disaster event metadata | `id`, `name`, `disaster_type`, `region`, `status`, `start_time` | Parent to `study_areas`, `zones`, `facilities`, `rescue_priorities` |
| `study_areas` | Source Data | Bounding box / study area geometry (SRID 4326) | `id`, `event_id`, `name`, `geometry`, `area_sq_km` | Belongs to `events`; Parent to `zones` |
| `zones` | Source Data | Sub-regional analysis polygons | `id`, `event_id`, `study_area_id`, `zone_code`, `geometry`, `area_sq_km` | Belongs to `events`, `study_areas`; Parent to `zone_features`, `vulnerability_scores`, `rescue_priorities` |
| `zone_features` | Risk Data | Vector features per zone (hazard, exposure, accessibility) | `zone_id`, `hazard_score`, `population_exposure`, `road_accessibility_score`, `connectivity_score` | 1-to-1 with `zones` |
| `facilities` | Facility Data | Emergency infrastructure (hospitals, shelters) | `id`, `name`, `facility_type`, `geometry`, `address`, `capacity`, `status` | Belongs to `events`; Joined via `zone_facility_access` |
| `zone_facility_access` | Facility Data | Distance, travel time, and road status between zone & facility | `zone_id`, `facility_id`, `distance_km`, `estimated_travel_time_minutes`, `accessibility_score`, `road_status` | FK to `zones` and `facilities` |
| `satellite_imagery` | Metadata | Satellite scene metadata and storage path references | `id`, `event_id`, `source`, `satellite`, `sensor`, `file_url`, `thumbnail_url`, `processing_status` | Belongs to `events`, `study_areas`; Parent to `affected_area_detections` |
| `model_versions` | AI Data | AI/ML model registry for versioning & traceability | `id`, `model_name`, `model_type`, `version`, `framework`, `metrics`, `artifact_url` | Referenced by `vulnerability_scores`, `rescue_priorities`, `affected_area_detections` |
| `affected_area_detections` | AI Output | AI-detected flood polygons (MultiPolygon) from satellite scenes | `id`, `event_id`, `satellite_image_id`, `model_version_id`, `affected_area_geometry`, `confidence_score` | FK to `events`, `satellite_imagery`, `model_versions` |
| `vulnerability_scores` | AI Output / Risk | Modeled composite vulnerability score (0–100) | `id`, `zone_id`, `model_version_id`, `vulnerability_score`, `confidence_score`, `calculation_method` | Belongs to `zones`, `model_versions` |
| `rescue_priorities` | AI Output / Risk | Ranked rescue priorities (`critical`, `high`, `medium`, `low`) | `id`, `event_id`, `zone_id`, `priority_rank`, `priority_level`, `silent_high_risk`, `recommended_action` | Belongs to `events`, `zones` |
| `connectivity_status` | Risk / Evidence | Telecom signal & report availability for silent risk detection | `zone_id`, `connectivity_score`, `report_count`, `communication_available` | Belongs to `zones` |
| `evidence` | Evidence Data | Multi-source evidence records (satellite, road, telecom, reports) | `id`, `event_id`, `zone_id`, `evidence_type`, `source`, `description`, `confidence_score` | Belongs to `events`, `zones` |
| `zone_reports` | Evidence Data | Field/crowd submissions (zero personal data collected) | `id`, `zone_id`, `source_type`, `description`, `report_status`, `verified` | Belongs to `zones` |
| `human_overrides` | Human Override | Operator priority adjustments with mandatory audit justification | `id`, `event_id`, `zone_id`, `original_priority`, `new_priority`, `reason`, `operator_id` | Belongs to `events`, `zones` |
| `audit_logs` | Audit Data | System-wide audit log for mutations | `id`, `table_name`, `action`, `user_id`, `old_data`, `new_data` | System log |
| `predictions` | AI Output | Forecasted risk metrics over future time horizons | `id`, `zone_id`, `model_version_id`, `horizon_hours`, `predicted_hazard_score` | Belongs to `zones`, `model_versions` |
| `generated_reports` | Output Data | Exported PDF/executive summary report metadata | `id`, `event_id`, `report_type`, `file_url`, `created_at` | Belongs to `events` |

---

## 2. Existing Seed Data `[SIMULATED / DEMO DATA]`

> **NOTICE:** All data listed below is **SIMULATED / FABRICATED** for SIH 2024 demonstration purposes in the Bandra–Kurla Complex (BKC) region, Mumbai. It is NOT real operational disaster data.

### Disaster Event
- **ID:** `11111111-0000-4000-a000-000000000001`
- **Name:** `[SIMULATED] Mumbai Urban Flood 2024 -- SIH Demo`
- **Disaster Type:** `urban_flood`
- **Region:** `Bandra-Kurla Complex (BKC), Mumbai, Maharashtra`
- **Status:** `active`

### Zones (Z001 – Z007) & Risk Scores
| Zone Code | Zone ID | Hazard Score | Pop. Exposure | Vuln Score | Priority Rank | Priority Level | Silent High Risk |
|---|---|---|---|---|---|---|---|
| **Z004** | `a4a4a4a4-0000-4000-a000-000000000004` | 92.0 | 31,000 | **89.0** | **Rank 1** | `critical` | **TRUE** |
| **Z001** | `a1a1a1a1-0000-4000-a000-000000000001` | 88.0 | 24,000 | **82.0** | **Rank 2** | `critical` | **TRUE** |
| **Z007** | `a7a7a7a7-0000-4000-a000-000000000007` | 70.0 | 15,000 | **70.0** | **Rank 3** | `high` | FALSE |
| **Z002** | `a2a2a2a2-0000-4000-a000-000000000002` | 75.0 | 18,000 | **65.0** | **Rank 4** | `high` | FALSE |
| **Z003** | `a3a3a3a3-0000-4000-a000-000000000003` | 55.0 | 12,000 | **44.0** | **Rank 5** | `medium` | FALSE |
| **Z005** | `a5a5a5a5-0000-4000-a000-000000000005` | 48.0 | 9,500 | **35.0** | **Rank 6** | `low` | FALSE |
| **Z006** | `a6a6a6a6-0000-4000-a000-000000000006` | 32.0 | 7,000 | **26.0** | **Rank 7** | `low` | FALSE |

### Silent High-Risk Indicators
- **Z004** & **Z001** have `silent_high_risk = true`.
- **Reason:** High hazard scores (88–92) combined with severe communication blackouts (connectivity scores 8–20 and reporting scores 8–15).
- **Recommended Action for Z004:** `"[SIMULATED] Recommend aerial reconnaissance of Z004. Very high modeled vulnerability, near-zero communication signal, all road routes blocked. High-uncertainty zone -- requires independent ground or aerial verification before rescue deployment."`

### Emergency Facilities
- **Hospitals:**
  - `[SIMULATED] Bandra General Hospital` (Capacity: 350, Status: `operational`)
  - `[SIMULATED] Dharavi Community Hospital` (Capacity: 180, Status: `operational`)
  - `[SIMULATED] Kurla District Hospital` (Capacity: 220, Status: `damaged`)
- **Shelters:**
  - `[SIMULATED] BKC Emergency Shelter Alpha` (Capacity: 1,200, Status: `operational`)
  - `[SIMULATED] Dharavi Relief Camp` (Capacity: 800, Status: `operational`)
  - `[SIMULATED] Chunabhatti Community Shelter` (Capacity: 500, Status: `operational`)

---

## 3. Satellite Data Status

- **Satellite Scenes Logged:**
  1. `Sentinel-1A` (Source: `Copernicus Emergency Management Service`, Sensor: `SAR C-band (IW)`, Image Type: `SAR`, Acquisition: `2024-07-15 06:28:00+05:30`)
  2. `RESOURCESAT-2A` (Source: `ISRO BHUVAN National Remote Sensing Centre`, Sensor: `LISS-IV`, Image Type: `optical`, Acquisition: `2024-07-15 10:12:00+05:30`)
- **Detection Polygon:**
  - `affected_area_detections` record linked to `Sentinel-1A` scene (`affected_area_sq_km = 6.8`, `confidence_score = 0.82`, method: `SAR_change_detection`).
- **Physical Assets Note:** The database contains **satellite scene metadata and string storage paths ONLY**. **No physical image files (.tif / .png blobs) exist.**

---

## 4. AI-Related Backend Data & Model Traceability

### AI Inputs
Vector feature columns in `zone_features`:
- `hazard_score`
- `population_exposure`
- `vulnerable_population_indicator`
- `road_accessibility_score`
- `hospital_access_score`
- `connectivity_score`
- `reporting_score`

### Model Registry
- **Model Name:** `ResQVision-FloodVulnerability`
- **Version:** `v0.1-sih-demo`
- **Framework:** `python-rules` (Rule-based demonstration model)

### AI Outputs
- `vulnerability_scores.vulnerability_score` (0.0 to 100.0)
- `rescue_priorities.priority_level` (`critical`, `high`, `medium`, `low`)
- `rescue_priorities.priority_rank` (1 to N)
- `rescue_priorities.silent_high_risk` (boolean indicator)
- `affected_area_detections.affected_area_geometry` (MultiPolygon WGS84)

### Model Confidence & Human Oversight
- `confidence_score` (0.0 to 1.0) represents **model statistical probability** — NOT ground truth certainty.
- Operators can submit overrides via `human_overrides` with a mandatory string justification (`reason` min 11 characters).

---

## 5. FastAPI API Endpoints & Response Specs

All 7 endpoints are read-only (`GET`) located under `/api/v1`:

### 1. `GET /api/v1/events`
- **Purpose:** List all disaster events.
- **Parameters:** None.
- **Response:** `{ "events": [EventResponse], "count": int }`

### 2. `GET /api/v1/events/{event_id}`
- **Purpose:** Get specific event details by UUID.
- **Parameters:** `event_id` (Path, UUID).
- **Response:** `EventResponse`

### 3. `GET /api/v1/events/{event_id}/zones`
- **Purpose:** List zones under a disaster event.
- **Parameters:** `event_id` (Path, UUID).
- **Response:** `List[ZoneResponse]`

### 4. `GET /api/v1/events/{event_id}/priorities`
- **Purpose:** Get rescue priorities ordered by `priority_rank` (1 = highest priority).
- **Parameters:** `event_id` (Path, UUID).
- **Response:** `List[RescuePriorityResponse]`

### 5. `GET /api/v1/zones/{zone_id}`
- **Purpose:** Composite risk overview joining hazard, exposure, vulnerability, and priority.
- **Parameters:** `zone_id` (Path, UUID).
- **Response:** `ZoneRiskOverviewResponse`

### 6. `GET /api/v1/zones/{zone_id}/evidence`
- **Purpose:** Observational evidence records linked to a zone.
- **Parameters:** `zone_id` (Path, UUID).
- **Response:** `List[EvidenceResponse]`

### 7. `GET /api/v1/zones/{zone_id}/facilities`
- **Purpose:** Accessible emergency facilities sorted by distance (`distance_km` ascending).
- **Parameters:** `zone_id` (Path, UUID).
- **Response:** `List[FacilityAccessItem]`

---

## 6. Validation Proof

- **Database Validation:** `17/17` test groups passed (PostGIS, RLS, score constraints, foreign key constraints, functions, triggers).
- **API Integration Validation:** `11/11` integration tests passed (HTTP 200/404 handling, CORS preflight headers, Pydantic V2 serialization).

---

## 7. Security Architecture

- **Encapsulation:** Database credentials, Supabase connection strings, and service-role keys are kept strictly on the backend inside `.env`.
- **Frontend Access:** Frontend applications communicate ONLY with FastAPI HTTP endpoints (`/api/v1`). Zero direct database access is required.

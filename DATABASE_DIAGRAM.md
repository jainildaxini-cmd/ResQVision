# ResQVision — Database ER Diagram

> [!NOTE]
> This diagram shows the primary table relationships. Geometry columns, CHECK constraints, and indexes are described in `DATABASE_README.md`.

## Entity-Relationship Diagram

```mermaid
erDiagram
    events {
        UUID id PK
        TEXT name
        TEXT disaster_type
        TEXT status
        TIMESTAMPTZ start_time
        TIMESTAMPTZ end_time
    }

    study_areas {
        UUID id PK
        UUID event_id FK
        TEXT name
        GEOMETRY geometry
        NUMERIC area_sq_km
    }

    zones {
        UUID id PK
        UUID event_id FK
        UUID study_area_id FK
        TEXT zone_code
        GEOMETRY geometry
        NUMERIC area_sq_km
    }

    zone_features {
        UUID id PK
        UUID zone_id FK
        NUMERIC hazard_score
        INTEGER population_exposure
        NUMERIC road_accessibility_score
        NUMERIC connectivity_score
        NUMERIC vulnerability_indicator
        NUMERIC data_completeness_score
    }

    facilities {
        UUID id PK
        TEXT name
        TEXT facility_type
        GEOMETRY geometry
        INTEGER capacity
        TEXT status
        UUID event_id FK
    }

    zone_facility_access {
        UUID id PK
        UUID zone_id FK
        UUID facility_id FK
        NUMERIC distance_km
        NUMERIC accessibility_score
        TEXT road_status
    }

    satellite_imagery {
        UUID id PK
        UUID event_id FK
        UUID study_area_id FK
        TEXT satellite
        TIMESTAMPTZ acquisition_time
        TEXT file_url
        TEXT processing_status
    }

    model_versions {
        UUID id PK
        TEXT model_name
        TEXT version
        TEXT framework
        JSONB metrics
    }

    affected_area_detections {
        UUID id PK
        UUID event_id FK
        UUID satellite_image_id FK
        UUID model_version_id FK
        GEOMETRY affected_area_geometry
        NUMERIC confidence_score
    }

    vulnerability_scores {
        UUID id PK
        UUID zone_id FK
        UUID model_version_id FK
        NUMERIC hazard_component
        NUMERIC population_component
        NUMERIC connectivity_component
        NUMERIC vulnerability_score
        NUMERIC confidence_score
    }

    rescue_priorities {
        UUID id PK
        UUID event_id FK
        UUID zone_id FK
        UUID vulnerability_score_id FK
        INTEGER priority_rank
        TEXT priority_level
        BOOLEAN silent_high_risk
        TEXT recommended_action
    }

    connectivity_status {
        UUID id PK
        UUID zone_id FK
        NUMERIC connectivity_score
        BOOLEAN communication_available
        TEXT source
    }

    evidence {
        UUID id PK
        UUID event_id FK
        UUID zone_id FK
        TEXT evidence_type
        GEOMETRY geometry
        NUMERIC confidence_score
    }

    predictions {
        UUID id PK
        UUID zone_id FK
        UUID model_version_id FK
        NUMERIC current_risk_score
        NUMERIC predicted_risk_score
        INTEGER prediction_horizon_hours
    }

    zone_reports {
        UUID id PK
        UUID zone_id FK
        TEXT source_type
        TEXT report_status
        BOOLEAN verified
        GEOMETRY location
    }

    generated_reports {
        UUID id PK
        UUID event_id FK
        TEXT report_type
        TEXT file_url
    }

    audit_logs {
        UUID id PK
        UUID event_id FK
        UUID zone_id FK
        TEXT action
        TEXT actor_type
        JSONB old_data
        JSONB new_data
    }

    human_overrides {
        UUID id PK
        UUID event_id FK
        UUID zone_id FK
        TEXT original_priority
        TEXT new_priority
        TEXT reason
        UUID operator_id
    }

    %% Core pipeline relationships
    events ||--o{ study_areas : "has"
    events ||--o{ zones : "contains"
    study_areas ||--o{ zones : "subdivided into"
    zones ||--o{ zone_features : "has"
    zones ||--o{ vulnerability_scores : "scored by"
    zones ||--o{ rescue_priorities : "prioritized as"
    zones ||--o{ connectivity_status : "monitored by"
    zones ||--o{ evidence : "supported by"
    zones ||--o{ predictions : "forecast for"
    zones ||--o{ zone_reports : "reported on"
    zones ||--o{ human_overrides : "corrected via"
    zones ||--o{ audit_logs : "audited in"

    %% Facility relationships
    events ||--o{ facilities : "activates"
    zones ||--o{ zone_facility_access : "has access to"
    facilities ||--o{ zone_facility_access : "accessed from"

    %% Satellite pipeline
    events ||--o{ satellite_imagery : "imaged by"
    study_areas ||--o{ satellite_imagery : "covered by"
    satellite_imagery ||--o{ affected_area_detections : "analyzed into"
    model_versions ||--o{ affected_area_detections : "produced by"
    model_versions ||--o{ vulnerability_scores : "computed by"
    model_versions ||--o{ predictions : "forecasted by"

    %% Reporting
    events ||--o{ generated_reports : "generates"
    rescue_priorities ||--o{ vulnerability_scores : "references"
    events ||--o{ rescue_priorities : "ranks zones for"
    events ||--o{ human_overrides : "overrides in"
    events ||--o{ audit_logs : "logged for"
```

---

## Key Relationship Groups

### Core Analysis Pipeline

```
events ──→ study_areas ──→ satellite_imagery
              │                    │
              │                    ↓
              │         affected_area_detections
              │                    │ (model_versions)
              ↓
           zones ──→ zone_features
              │
              ↓
    vulnerability_scores ← model_versions
              │
              ↓
    rescue_priorities
              │
              ↓
    human_overrides (human-in-the-loop)
```

### Supporting Systems

```
zones ──→ zone_facility_access ──→ facilities
zones ──→ connectivity_status
zones ──→ evidence
zones ──→ predictions ← model_versions
zones ──→ zone_reports
zones ──→ audit_logs
```

---

## Table Cardinality Summary

| Relationship | Cardinality |
|---|---|
| event → study_areas | 1 : many |
| event → zones | 1 : many |
| study_area → zones | 1 : many |
| zone → zone_features | 1 : 1 (typically) |
| zone → vulnerability_scores | 1 : many (history) |
| zone → rescue_priorities | 1 : many (history) |
| zone → zone_facility_access | 1 : many |
| facility → zone_facility_access | 1 : many |
| satellite_imagery → affected_area_detections | 1 : many |
| model_version → vulnerability_scores | 1 : many |
| vulnerability_score → rescue_priority | 1 : 1 (reference) |

---

## Score Field Conventions

| Convention | Tables |
|---|---|
| `0–100` scale (higher = worse for hazard/impact) | `hazard_score`, `infrastructure_impact_score` |
| `0–100` scale (higher = better) | `road_accessibility_score`, `hospital_access_score`, `connectivity_score` |
| `0–100` aggregate (higher = more vulnerable) | `vulnerability_score` |
| `0.0–1.0` confidence (model certainty) | All `confidence_score` columns |
| `1 = highest priority` | `priority_rank` |

> [!NOTE]
> All score interpretations are documented inline in each migration file. Vulnerability component weights are illustrative — not scientifically validated.

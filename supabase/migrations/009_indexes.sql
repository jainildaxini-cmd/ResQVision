-- ============================================================
-- ResQVision: Migration 009 — Indexes
-- ============================================================
-- All indexes are created with IF NOT EXISTS to allow safe re-runs.
-- Rationale is documented inline for each index.
--
-- INDEX TYPES:
--   GIST  — Spatial indexes for geometry columns (ST_Intersects, ST_DWithin, etc.)
--   B-tree — Equality/range queries, FK JOINs, ORDER BY, WHERE filters
-- ============================================================

-- ============================================================
-- SECTION 1: GIST SPATIAL INDEXES
-- PostGIS operations (ST_Intersects, ST_Contains, ST_DWithin, ST_Distance)
-- require GIST indexes for acceptable query performance on large datasets.
-- ============================================================

-- study_areas.geometry
-- Used by: zone-to-study-area containment checks, map rendering queries
CREATE INDEX IF NOT EXISTS idx_study_areas_geometry
    ON study_areas USING GIST (geometry);

-- zones.geometry
-- MOST IMPORTANT spatial index — used by every map query, spatial join,
-- and nearest-facility calculation in ResQVision
CREATE INDEX IF NOT EXISTS idx_zones_geometry
    ON zones USING GIST (geometry);

-- facilities.geometry
-- Used by: ST_DWithin nearest-hospital/shelter queries, map clustering
CREATE INDEX IF NOT EXISTS idx_facilities_geometry
    ON facilities USING GIST (geometry);

-- affected_area_detections.affected_area_geometry
-- Used by: spatial overlap queries to find which zones are within detected areas
CREATE INDEX IF NOT EXISTS idx_affected_area_detections_geometry
    ON affected_area_detections USING GIST (affected_area_geometry);

-- evidence.geometry
-- Used by: spatial evidence lookup, map display of evidence points/polygons
CREATE INDEX IF NOT EXISTS idx_evidence_geometry
    ON evidence USING GIST (geometry);

-- zone_reports.location
-- Used by: field report location queries, nearby report searches
CREATE INDEX IF NOT EXISTS idx_zone_reports_location
    ON zone_reports USING GIST (location);

-- ============================================================
-- SECTION 2: B-TREE INDEXES — FOREIGN KEYS
-- PostgreSQL does NOT auto-create indexes on FK columns.
-- Without these, JOIN operations on large tables cause sequential scans.
-- ============================================================

CREATE INDEX IF NOT EXISTS idx_study_areas_event_id
    ON study_areas (event_id);
    -- Used by: GET /events/{id} to list study areas

CREATE INDEX IF NOT EXISTS idx_zones_event_id
    ON zones (event_id);
    -- Used by: GET /zones?event_id=... (primary dashboard query)

CREATE INDEX IF NOT EXISTS idx_zones_study_area_id
    ON zones (study_area_id);
    -- Used by: zooming into a study area on the map

CREATE INDEX IF NOT EXISTS idx_zone_features_zone_id
    ON zone_features (zone_id);
    -- Used by: every vulnerability calculation JOIN

CREATE INDEX IF NOT EXISTS idx_zone_facility_access_zone_id
    ON zone_facility_access (zone_id);
    -- Used by: facility access lookups per zone

CREATE INDEX IF NOT EXISTS idx_zone_facility_access_facility_id
    ON zone_facility_access (facility_id);
    -- Used by: reverse lookup — which zones does this facility serve?

CREATE INDEX IF NOT EXISTS idx_satellite_imagery_event_id
    ON satellite_imagery (event_id);
    -- Used by: GET /satellite?event_id=...

CREATE INDEX IF NOT EXISTS idx_satellite_imagery_study_area_id
    ON satellite_imagery (study_area_id);

CREATE INDEX IF NOT EXISTS idx_affected_area_detections_event_id
    ON affected_area_detections (event_id);
    -- Used by: listing all detections for an event

CREATE INDEX IF NOT EXISTS idx_affected_area_detections_image_id
    ON affected_area_detections (satellite_image_id);
    -- Used by: tracing which detections came from a specific image

CREATE INDEX IF NOT EXISTS idx_vulnerability_scores_zone_id
    ON vulnerability_scores (zone_id);
    -- Used by: every score lookup (LATERAL join in views)

CREATE INDEX IF NOT EXISTS idx_vulnerability_scores_model_version_id
    ON vulnerability_scores (model_version_id);
    -- Used by: model-specific result filtering

CREATE INDEX IF NOT EXISTS idx_rescue_priorities_event_id
    ON rescue_priorities (event_id);
    -- Used by: all priority dashboard queries

CREATE INDEX IF NOT EXISTS idx_rescue_priorities_zone_id
    ON rescue_priorities (zone_id);

CREATE INDEX IF NOT EXISTS idx_connectivity_status_zone_id
    ON connectivity_status (zone_id);

CREATE INDEX IF NOT EXISTS idx_evidence_event_id
    ON evidence (event_id);

CREATE INDEX IF NOT EXISTS idx_evidence_zone_id
    ON evidence (zone_id);

CREATE INDEX IF NOT EXISTS idx_predictions_zone_id
    ON predictions (zone_id);

CREATE INDEX IF NOT EXISTS idx_zone_reports_zone_id
    ON zone_reports (zone_id);

CREATE INDEX IF NOT EXISTS idx_audit_logs_event_id
    ON audit_logs (event_id);

CREATE INDEX IF NOT EXISTS idx_audit_logs_zone_id
    ON audit_logs (zone_id);

CREATE INDEX IF NOT EXISTS idx_human_overrides_event_id
    ON human_overrides (event_id);

CREATE INDEX IF NOT EXISTS idx_human_overrides_zone_id
    ON human_overrides (zone_id);

-- ============================================================
-- SECTION 3: B-TREE INDEXES — QUERY FILTERS AND ORDERING
-- ============================================================

-- events: Frequently filtered by type, status, and time range
CREATE INDEX IF NOT EXISTS idx_events_disaster_type
    ON events (disaster_type);
    -- Used by: filtering dashboard to show only flood events

CREATE INDEX IF NOT EXISTS idx_events_status
    ON events (status);
    -- Used by: filtering active/monitoring events (most common filter)

CREATE INDEX IF NOT EXISTS idx_events_start_time
    ON events (start_time DESC);
    -- Used by: chronological event listing, most recent event first

-- zones: zone_code lookup is common (API uses zone_code as human-readable ID)
CREATE INDEX IF NOT EXISTS idx_zones_zone_code
    ON zones (zone_code);

-- facilities: type-based filter is the most common facility query
CREATE INDEX IF NOT EXISTS idx_facilities_facility_type
    ON facilities (facility_type);
    -- Used by: "show all hospitals" / "show all shelters" queries

CREATE INDEX IF NOT EXISTS idx_facilities_status
    ON facilities (status);
    -- Used by: filtering to operational facilities only

-- satellite_imagery: time-ordered retrieval for latest imagery
CREATE INDEX IF NOT EXISTS idx_satellite_imagery_acquisition_time
    ON satellite_imagery (acquisition_time DESC);
    -- Used by: GET /satellite/latest

-- vulnerability_scores: ORDER BY score for priority dashboard ranking
CREATE INDEX IF NOT EXISTS idx_vulnerability_scores_score
    ON vulnerability_scores (vulnerability_score DESC);
    -- Used by: sorting zones by vulnerability

-- rescue_priorities: composite index for the primary dashboard query
-- (get priorities for event X, ordered by rank)
CREATE INDEX IF NOT EXISTS idx_rescue_priorities_rank_per_event
    ON rescue_priorities (event_id, priority_rank ASC);
    -- Used by: top_rescue_priorities view and get_top_rescue_priorities()

CREATE INDEX IF NOT EXISTS idx_rescue_priorities_priority_level
    ON rescue_priorities (priority_level);
    -- Used by: filtering to critical-only zones

-- Partial index for silent_high_risk zones — small subset, high dashboard value
CREATE INDEX IF NOT EXISTS idx_rescue_priorities_silent_high_risk
    ON rescue_priorities (event_id, silent_high_risk)
    WHERE silent_high_risk = TRUE;
    -- Used by: silent_high_risk_zones view — only indexes the relevant subset

-- audit_logs: time-ordered retrieval for admin review
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at
    ON audit_logs (created_at DESC);

-- human_overrides: time-ordered and by operator
CREATE INDEX IF NOT EXISTS idx_human_overrides_operator_id
    ON human_overrides (operator_id);
    -- Used by: operators reviewing their own override history

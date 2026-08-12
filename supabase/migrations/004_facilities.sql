-- ============================================================
-- ResQVision: Migration 004 — Facilities and Zone-Facility Access
-- ============================================================
-- Creates:
--   - facilities: Hospitals, shelters, emergency centers (as spatial points)
--   - zone_facility_access: Pre-computed access metrics zone ↔ facility
-- ============================================================

-- ============================================================
-- TABLE: facilities
-- Point-located emergency infrastructure.
-- Linked optionally to an event (for event-specific activation status).
-- ============================================================
CREATE TABLE IF NOT EXISTS facilities (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name            TEXT        NOT NULL,
    facility_type   TEXT        NOT NULL
                    CHECK (facility_type IN (
                        'hospital',
                        'shelter',
                        'fire_station',
                        'police_station',
                        'emergency_center',
                        'other'
                    )),
    geometry        GEOMETRY(POINT, 4326) NOT NULL,
    address         TEXT,
    capacity        INTEGER     CHECK (capacity >= 0),
    status          TEXT        NOT NULL DEFAULT 'operational'
                    CHECK (status IN ('operational', 'damaged', 'closed', 'unknown')),
    event_id        UUID
                    REFERENCES events(id) ON DELETE SET NULL,
    metadata        JSONB,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE facilities IS
    'Emergency facilities: hospitals, shelters, fire stations, etc. Geometry is a WGS84 POINT. GIST indexed in migration 009.';
COMMENT ON COLUMN facilities.event_id IS
    'Optional event link. NULL = facility exists independently of any event (baseline data).';
COMMENT ON COLUMN facilities.metadata IS
    'Flexible JSONB for facility-specific attributes: specialist units, contact info, bed counts, etc.';
COMMENT ON COLUMN facilities.capacity IS
    'Approximate capacity in persons. May be NULL if unknown.';

CREATE TRIGGER trg_facilities_updated_at
    BEFORE UPDATE ON facilities
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- TABLE: zone_facility_access
-- Pre-computed route metrics between zones and nearby facilities.
-- Populated by the backend (routing analysis / distance computation).
-- UNIQUE(zone_id, facility_id) prevents duplicate calculations.
-- ============================================================
CREATE TABLE IF NOT EXISTS zone_facility_access (
    id                              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    zone_id                         UUID        NOT NULL
                                    REFERENCES zones(id) ON DELETE CASCADE,
    facility_id                     UUID        NOT NULL
                                    REFERENCES facilities(id) ON DELETE CASCADE,
    distance_km                     NUMERIC     CHECK (distance_km >= 0),
    estimated_travel_time_minutes   NUMERIC     CHECK (estimated_travel_time_minutes >= 0),
    accessibility_score             NUMERIC     CHECK (accessibility_score BETWEEN 0 AND 100),
    road_status                     TEXT
                                    CHECK (road_status IN ('clear', 'partially_blocked', 'blocked', 'unknown')),
    calculated_at                   TIMESTAMPTZ,

    -- Prevent duplicate zone/facility pairs
    CONSTRAINT zone_facility_access_unique
        UNIQUE (zone_id, facility_id)
);

COMMENT ON TABLE zone_facility_access IS
    'Pre-computed access metrics between zones and facilities. One row per zone-facility pair.';
COMMENT ON COLUMN zone_facility_access.accessibility_score IS
    '0=completely inaccessible, 100=fully accessible. Combines distance and road_status.';
COMMENT ON COLUMN zone_facility_access.road_status IS
    'Current road condition. blocked=route not usable; partially_blocked=passable with caution.';
COMMENT ON COLUMN zone_facility_access.calculated_at IS
    'When the route was last computed. Recalculate when road_status changes.';

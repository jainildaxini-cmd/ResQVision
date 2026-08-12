-- ============================================================
-- ResQVision: Migration 002 — Events and Study Areas
-- ============================================================
-- Creates:
--   - events: Top-level disaster event container
--   - study_areas: Geographic boundary for analysis
--   - update_updated_at_column(): Shared trigger function
-- ============================================================

-- ============================================================
-- SHARED TRIGGER FUNCTION
-- Updates updated_at on any row modification.
-- Defined here (migration 002) and reused across all tables.
-- ============================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION update_updated_at_column() IS
    'Shared trigger: sets updated_at = NOW() on any UPDATE. Used across all tables with updated_at columns.';

-- ============================================================
-- TABLE: events
-- The root anchor for all ResQVision analysis.
-- Every zone, satellite image, score, and priority is linked to an event.
-- ============================================================
CREATE TABLE IF NOT EXISTS events (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name            TEXT        NOT NULL,
    disaster_type   TEXT        NOT NULL
                    CHECK (disaster_type IN (
                        'urban_flood',
                        'earthquake',
                        'cyclone',
                        'wildfire',
                        'landslide'
                    )),
    description     TEXT,
    region          TEXT,
    status          TEXT        NOT NULL DEFAULT 'active'
                    CHECK (status IN ('active', 'resolved', 'monitoring', 'closed')),
    start_time      TIMESTAMPTZ,
    end_time        TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Logical constraint: end_time must be after or equal to start_time
    CONSTRAINT events_end_after_start
        CHECK (end_time IS NULL OR end_time >= start_time)
);

COMMENT ON TABLE events IS
    'Disaster events managed by ResQVision. Every zone, score, and priority is anchored to an event.';
COMMENT ON COLUMN events.disaster_type IS
    'MVP focuses on urban_flood. Other types reserved for future phases.';
COMMENT ON COLUMN events.status IS
    'active=ongoing, monitoring=watch mode, resolved=event over, closed=archived.';
COMMENT ON COLUMN events.end_time IS
    'NULL while event is active.';

CREATE TRIGGER trg_events_updated_at
    BEFORE UPDATE ON events
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- TABLE: study_areas
-- Geographic polygon defining the spatial scope of an event's analysis.
-- A single event can have multiple study areas (e.g. different watersheds).
-- ============================================================
CREATE TABLE IF NOT EXISTS study_areas (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id        UUID        NOT NULL
                    REFERENCES events(id) ON DELETE RESTRICT,
    name            TEXT        NOT NULL,
    geometry        GEOMETRY(POLYGON, 4326) NOT NULL,
    area_sq_km      NUMERIC     CHECK (area_sq_km > 0),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE study_areas IS
    'Geographic boundaries defining the area of analysis for a given event. Geometry is WGS84 (SRID 4326).';
COMMENT ON COLUMN study_areas.geometry IS
    'WGS84 POLYGON. GIST indexed in migration 009. Do not store raster data here — use satellite_imagery table.';
COMMENT ON COLUMN study_areas.area_sq_km IS
    'Pre-calculated area. Can be computed via ST_Area(ST_Transform(geometry, 3857)) / 1e6.';

CREATE TRIGGER trg_study_areas_updated_at
    BEFORE UPDATE ON study_areas
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

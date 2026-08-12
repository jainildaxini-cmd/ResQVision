-- ============================================================
-- ResQVision: Migration 003 — Zones and Zone Features
-- ============================================================
-- Creates:
--   - zones: Sub-areas within a study area, independently scored
--   - zone_features: Feature vector per zone (0–100 scale scores)
-- ============================================================

-- ============================================================
-- TABLE: zones
-- Subdivisions of a study area. The atomic unit of risk assessment.
-- Each zone gets its own vulnerability score and rescue priority.
-- ============================================================
CREATE TABLE IF NOT EXISTS zones (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id        UUID        NOT NULL
                    REFERENCES events(id) ON DELETE RESTRICT,
    study_area_id   UUID
                    REFERENCES study_areas(id) ON DELETE SET NULL,
    zone_code       TEXT        NOT NULL,
    geometry        GEOMETRY(POLYGON, 4326) NOT NULL,
    area_sq_km      NUMERIC     CHECK (area_sq_km > 0),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- zone_code must be unique within a single event
    CONSTRAINT zones_unique_code_per_event
        UNIQUE (event_id, zone_code)
);

COMMENT ON TABLE zones IS
    'Sub-areas within a study area. Each zone is independently scored and prioritized. The atomic unit of ResQVision analysis.';
COMMENT ON COLUMN zones.zone_code IS
    'Short identifier unique within an event. Example: Z001, Z002, BKC-NORTH.';
COMMENT ON COLUMN zones.geometry IS
    'WGS84 POLYGON. GIST indexed in migration 009.';

CREATE TRIGGER trg_zones_updated_at
    BEFORE UPDATE ON zones
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- TABLE: zone_features
-- The feature vector for each zone used by the vulnerability model.
--
-- SCALE: All score fields use 0 (worst) to 100 (best) unless noted.
-- EXCEPTION: hazard_score uses 0 (no hazard) to 100 (maximum hazard).
--   Higher hazard_score = more dangerous.
--   Higher road_accessibility_score = better access (inverted risk).
--
-- IMPORTANT NOTES:
--   - population_exposure: aggregate zone estimate, NOT individual data
--   - vulnerable_population_indicator: composite index, NOT personal data
--   - data_completeness_score: tracks how many indicators have valid data
-- ============================================================
CREATE TABLE IF NOT EXISTS zone_features (
    id                              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    zone_id                         UUID        NOT NULL
                                    REFERENCES zones(id) ON DELETE CASCADE,

    -- Hazard: 0=no flood hazard, 100=catastrophic flood hazard
    hazard_score                    NUMERIC     CHECK (hazard_score BETWEEN 0 AND 100),

    -- Population: raw estimated count (no individual data stored)
    population_exposure             INTEGER     CHECK (population_exposure >= 0),

    -- Aggregate vulnerability of resident population (0=low, 100=high)
    vulnerable_population_indicator NUMERIC     CHECK (vulnerable_population_indicator BETWEEN 0 AND 100),

    -- Accessibility scores: 0=completely inaccessible, 100=fully accessible
    road_accessibility_score        NUMERIC     CHECK (road_accessibility_score BETWEEN 0 AND 100),
    hospital_access_score           NUMERIC     CHECK (hospital_access_score BETWEEN 0 AND 100),
    shelter_access_score            NUMERIC     CHECK (shelter_access_score BETWEEN 0 AND 100),

    -- Infrastructure impact: 0=undamaged, 100=completely destroyed
    infrastructure_impact_score     NUMERIC     CHECK (infrastructure_impact_score BETWEEN 0 AND 100),

    -- Connectivity: 0=no communication, 100=full communication
    connectivity_score              NUMERIC     CHECK (connectivity_score BETWEEN 0 AND 100),
    reporting_score                 NUMERIC     CHECK (reporting_score BETWEEN 0 AND 100),

    -- Optional future-risk indicator: 0=stable, 100=rapidly worsening
    forecasted_hazard_growth        NUMERIC     CHECK (forecasted_hazard_growth BETWEEN 0 AND 100),

    -- Data quality: fraction of indicators with valid data (0=all missing, 100=all present)
    data_completeness_score         NUMERIC     CHECK (data_completeness_score BETWEEN 0 AND 100),

    calculated_at                   TIMESTAMPTZ,
    created_at                      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at                      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE zone_features IS
    'Feature vector per zone. All scores 0–100. Populated by the AI/data pipeline. No individual-level personal data stored.';
COMMENT ON COLUMN zone_features.population_exposure IS
    'Estimated number of people in the zone. Aggregate estimate only — no individual-level data.';
COMMENT ON COLUMN zone_features.vulnerable_population_indicator IS
    'Composite indicator (0–100) representing aggregate vulnerability characteristics. No personal data.';
COMMENT ON COLUMN zone_features.connectivity_score IS
    'Low score means limited communication data. Absence of communication is UNCERTAINTY, not evidence of entrapment.';
COMMENT ON COLUMN zone_features.data_completeness_score IS
    '0=all indicators missing (score unreliable), 100=all indicators present (score reliable).';

CREATE TRIGGER trg_zone_features_updated_at
    BEFORE UPDATE ON zone_features
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- ResQVision: Migration 011 — SQL Functions
-- ============================================================
-- Creates 4 query functions for FastAPI backend use.
--
-- SECURITY DESIGN:
--   - All functions use SECURITY INVOKER (default), NOT SECURITY DEFINER.
--     SECURITY INVOKER means the function runs with the caller's permissions.
--     RLS policies on underlying tables are enforced normally.
--   - SECURITY DEFINER is NOT used here because:
--     * These functions only SELECT data
--     * Callers already have SELECT permissions via RLS
--     * SECURITY DEFINER would unnecessarily bypass RLS enforcement
--   - search_path is set explicitly on all functions as defense-in-depth.
--   - Functions are marked STABLE: no side effects, safe for query caching.
--
-- FUNCTIONS:
--   1. get_top_rescue_priorities(event_uuid)
--   2. get_zone_risk_overview(zone_uuid)
--   3. get_silent_high_risk_zones(event_uuid)
--   4. get_zone_evidence(zone_uuid)
-- ============================================================

-- ============================================================
-- FUNCTION 1: get_top_rescue_priorities
-- Returns all rescue priorities for an event, ordered by rank.
-- Equivalent to the top_rescue_priorities view but parameterized.
-- Use for: GET /events/{event_id}/priorities
-- ============================================================
CREATE OR REPLACE FUNCTION get_top_rescue_priorities(p_event_id UUID)
RETURNS TABLE (
    zone_id             UUID,
    zone_code           TEXT,
    priority_rank       INTEGER,
    priority_level      TEXT,
    priority_score      NUMERIC,
    silent_high_risk    BOOLEAN,
    recommended_action  TEXT,
    confidence_score    NUMERIC,
    vulnerability_score NUMERIC,
    generated_at        TIMESTAMPTZ
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public, extensions
AS $$
    SELECT
        z.id                AS zone_id,
        z.zone_code,
        rp.priority_rank,
        rp.priority_level,
        rp.priority_score,
        rp.silent_high_risk,
        rp.recommended_action,
        rp.confidence_score,
        vs.vulnerability_score,
        rp.generated_at
    FROM rescue_priorities rp
    JOIN zones z
        ON rp.zone_id = z.id
    LEFT JOIN vulnerability_scores vs
        ON rp.vulnerability_score_id = vs.id
    WHERE rp.event_id = p_event_id
    ORDER BY rp.priority_rank ASC NULLS LAST;
$$;

COMMENT ON FUNCTION get_top_rescue_priorities(UUID) IS
    'Returns all rescue priorities for an event ordered by rank. SECURITY INVOKER — caller must have SELECT on rescue_priorities and zones. Respects RLS.';

-- ============================================================
-- FUNCTION 2: get_zone_risk_overview
-- Returns the full risk profile for a single zone.
-- Use for: GET /zones/{zone_id}
-- ============================================================
CREATE OR REPLACE FUNCTION get_zone_risk_overview(p_zone_id UUID)
RETURNS TABLE (
    zone_id                         UUID,
    zone_code                       TEXT,
    event_id                        UUID,
    hazard_score                    NUMERIC,
    population_exposure             INTEGER,
    vulnerable_population_indicator NUMERIC,
    road_accessibility_score        NUMERIC,
    hospital_access_score           NUMERIC,
    shelter_access_score            NUMERIC,
    infrastructure_impact_score     NUMERIC,
    connectivity_score              NUMERIC,
    reporting_score                 NUMERIC,
    data_completeness_score         NUMERIC,
    vulnerability_score             NUMERIC,
    vulnerability_confidence        NUMERIC,
    calculation_method              TEXT,
    priority_rank                   INTEGER,
    priority_level                  TEXT,
    silent_high_risk                BOOLEAN,
    recommended_action              TEXT
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public, extensions
AS $$
    SELECT
        z.id                            AS zone_id,
        z.zone_code,
        z.event_id,
        zf.hazard_score,
        zf.population_exposure,
        zf.vulnerable_population_indicator,
        zf.road_accessibility_score,
        zf.hospital_access_score,
        zf.shelter_access_score,
        zf.infrastructure_impact_score,
        zf.connectivity_score,
        zf.reporting_score,
        zf.data_completeness_score,
        vs.vulnerability_score,
        vs.confidence_score             AS vulnerability_confidence,
        vs.calculation_method,
        rp.priority_rank,
        rp.priority_level,
        rp.silent_high_risk,
        rp.recommended_action
    FROM zones z
    LEFT JOIN zone_features zf
        ON zf.zone_id = z.id
    LEFT JOIN LATERAL (
        SELECT *
        FROM vulnerability_scores vs_inner
        WHERE vs_inner.zone_id = z.id
        ORDER BY vs_inner.created_at DESC
        LIMIT 1
    ) vs ON TRUE
    LEFT JOIN LATERAL (
        SELECT *
        FROM rescue_priorities rp_inner
        WHERE rp_inner.zone_id = z.id
        ORDER BY rp_inner.created_at DESC
        LIMIT 1
    ) rp ON TRUE
    WHERE z.id = p_zone_id
    LIMIT 1;
$$;

COMMENT ON FUNCTION get_zone_risk_overview(UUID) IS
    'Full risk profile for a single zone. Returns the most recent score and priority via LATERAL joins. SECURITY INVOKER — respects RLS.';

-- ============================================================
-- FUNCTION 3: get_silent_high_risk_zones
-- Returns zones with high hazard AND limited communication data for an event.
-- NOTE: "silent" means limited DATA — NOT confirmed trapped persons.
-- risk_characterization is a fixed, safe string.
-- Use for: GET /events/{event_id}/silent-zones
-- ============================================================
CREATE OR REPLACE FUNCTION get_silent_high_risk_zones(p_event_id UUID)
RETURNS TABLE (
    zone_id                 UUID,
    zone_code               TEXT,
    hazard_score            NUMERIC,
    population_exposure     INTEGER,
    connectivity_score      NUMERIC,
    reporting_score         NUMERIC,
    vulnerability_score     NUMERIC,
    priority_rank           INTEGER,
    risk_characterization   TEXT
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public, extensions
AS $$
    SELECT
        z.id                    AS zone_id,
        z.zone_code,
        zf.hazard_score,
        zf.population_exposure,
        zf.connectivity_score,
        zf.reporting_score,
        vs.vulnerability_score,
        rp.priority_rank,
        'high-risk zone with limited communication data'::TEXT AS risk_characterization
    FROM zones z
    LEFT JOIN zone_features zf
        ON zf.zone_id = z.id
    LEFT JOIN LATERAL (
        SELECT *
        FROM vulnerability_scores vs_inner
        WHERE vs_inner.zone_id = z.id
        ORDER BY vs_inner.created_at DESC
        LIMIT 1
    ) vs ON TRUE
    LEFT JOIN LATERAL (
        SELECT *
        FROM rescue_priorities rp_inner
        WHERE rp_inner.zone_id = z.id
        ORDER BY rp_inner.created_at DESC
        LIMIT 1
    ) rp ON TRUE
    WHERE
        z.event_id = p_event_id
        AND (zf.hazard_score >= 60 OR vs.vulnerability_score >= 60)
        AND (
            zf.connectivity_score  <= 40
            OR zf.reporting_score  <= 40
            OR rp.silent_high_risk = TRUE
        )
    ORDER BY vs.vulnerability_score DESC NULLS LAST;
$$;

COMMENT ON FUNCTION get_silent_high_risk_zones(UUID) IS
    'Returns zones with high hazard and limited communication data. risk_characterization text is immutable and must not imply confirmed entrapment. SECURITY INVOKER.';

-- ============================================================
-- FUNCTION 4: get_zone_evidence
-- Returns all evidence records for a zone, ordered by observation time.
-- Use for: GET /zones/{zone_id}/evidence
-- ============================================================
CREATE OR REPLACE FUNCTION get_zone_evidence(p_zone_id UUID)
RETURNS TABLE (
    evidence_id     UUID,
    evidence_type   TEXT,
    source          TEXT,
    description     TEXT,
    confidence_score NUMERIC,
    observed_at     TIMESTAMPTZ,
    source_url      TEXT
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public, extensions
AS $$
    SELECT
        id              AS evidence_id,
        evidence_type,
        source,
        description,
        confidence_score,
        observed_at,
        source_url
    FROM evidence
    WHERE zone_id = p_zone_id
    ORDER BY observed_at DESC NULLS LAST;
$$;

COMMENT ON FUNCTION get_zone_evidence(UUID) IS
    'Returns all evidence records for a zone ordered by observation time (most recent first). SECURITY INVOKER — respects RLS.';

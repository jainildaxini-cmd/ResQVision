-- ============================================================
-- ResQVision: Migration 010 — Database Views
-- ============================================================
-- Creates 5 views for the ResQVision dashboard and API:
--   1. zone_risk_overview       — Full risk picture per zone
--   2. top_rescue_priorities    — Highest-priority zones per event
--   3. silent_high_risk_zones   — High hazard + low communication data zones
--   4. zone_evidence_summary    — Evidence records per zone
--   5. facility_access_summary  — Zone-to-facility access metrics
--
-- DESIGN NOTES:
--   - LATERAL joins used to get the most recent score/priority per zone
--     without requiring application-level deduplication
--   - silent_high_risk_zones uses fixed terminology: communication absence
--     is NOT represented as proof of trapped persons
-- ============================================================

-- ============================================================
-- VIEW 1: zone_risk_overview
-- Complete risk picture for each zone: features + vulnerability + priority
-- Most comprehensive view — use for zone detail panels
-- ============================================================
CREATE OR REPLACE VIEW zone_risk_overview AS
SELECT
    -- Event context
    e.id                            AS event_id,
    e.name                          AS event_name,
    e.disaster_type,
    e.status                        AS event_status,

    -- Zone identity
    z.id                            AS zone_id,
    z.zone_code,
    z.geometry                      AS zone_geometry,
    z.area_sq_km,

    -- Zone features (from zone_features table)
    zf.hazard_score,
    zf.population_exposure,
    zf.vulnerable_population_indicator,
    zf.road_accessibility_score,
    zf.hospital_access_score,
    zf.shelter_access_score,
    zf.infrastructure_impact_score,
    zf.connectivity_score,
    zf.reporting_score,
    zf.forecasted_hazard_growth,
    zf.data_completeness_score,

    -- Most recent vulnerability score
    vs.vulnerability_score,
    vs.confidence_score             AS vulnerability_confidence,
    vs.calculation_method,
    vs.calculated_at                AS score_calculated_at,

    -- Most recent rescue priority
    rp.priority_rank,
    rp.priority_level,
    rp.priority_score,
    rp.silent_high_risk,
    rp.recommended_action,
    rp.confidence_score             AS priority_confidence,
    rp.generated_at                 AS priority_generated_at

FROM zones z
JOIN events e
    ON z.event_id = e.id
LEFT JOIN zone_features zf
    ON zf.zone_id = z.id
-- LATERAL: get the single most recent vulnerability score per zone
LEFT JOIN LATERAL (
    SELECT *
    FROM vulnerability_scores vs_inner
    WHERE vs_inner.zone_id = z.id
    ORDER BY vs_inner.created_at DESC
    LIMIT 1
) vs ON TRUE
-- LATERAL: get the single most recent rescue priority per zone
LEFT JOIN LATERAL (
    SELECT *
    FROM rescue_priorities rp_inner
    WHERE rp_inner.zone_id = z.id
    ORDER BY rp_inner.created_at DESC
    LIMIT 1
) rp ON TRUE;

COMMENT ON VIEW zone_risk_overview IS
    'Full risk profile per zone. Uses LATERAL joins to return the most recent vulnerability score and rescue priority. Central view for zone detail API responses.';

-- ============================================================
-- VIEW 2: top_rescue_priorities
-- Highest-priority zones for active/monitoring events, ordered by rank.
-- Designed for the main dashboard priority list.
-- ============================================================
CREATE OR REPLACE VIEW top_rescue_priorities AS
SELECT
    e.id                            AS event_id,
    e.name                          AS event_name,
    e.status                        AS event_status,

    z.id                            AS zone_id,
    z.zone_code,

    rp.priority_rank,
    rp.priority_level,
    rp.priority_score,
    rp.silent_high_risk,
    rp.recommended_action,
    rp.confidence_score,
    rp.generated_at,

    vs.vulnerability_score,
    vs.vulnerability_score          AS vulnerability_confidence

FROM rescue_priorities rp
JOIN zones z
    ON rp.zone_id = z.id
JOIN events e
    ON rp.event_id = e.id
LEFT JOIN vulnerability_scores vs
    ON rp.vulnerability_score_id = vs.id
WHERE
    e.status IN ('active', 'monitoring')
ORDER BY
    e.id,
    rp.priority_rank ASC;

COMMENT ON VIEW top_rescue_priorities IS
    'Rescue priorities for active/monitoring events, ordered by priority rank. Decision-support output — NOT autonomous rescue commands. Requires human responder verification.';

-- ============================================================
-- VIEW 3: silent_high_risk_zones
-- Zones showing high hazard + high population + low communication data.
--
-- CRITICAL TERMINOLOGY:
-- "Silent" means limited communication DATA — not confirmed trapped persons.
-- The view returns a fixed risk_characterization string enforcing this.
-- Do NOT modify this view to use language implying confirmed entrapment.
-- ============================================================
CREATE OR REPLACE VIEW silent_high_risk_zones AS
SELECT
    e.id                            AS event_id,
    e.name                          AS event_name,

    z.id                            AS zone_id,
    z.zone_code,
    z.geometry                      AS zone_geometry,

    zf.hazard_score,
    zf.population_exposure,
    zf.connectivity_score,
    zf.reporting_score,
    zf.data_completeness_score,

    vs.vulnerability_score,
    rp.priority_level,
    rp.priority_rank,

    -- Fixed characterization: absence of communication ≠ confirmed entrapment
    'high-risk zone with limited communication data'::TEXT  AS risk_characterization

FROM zones z
JOIN events e
    ON z.event_id = e.id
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
    -- High hazard OR high vulnerability score
    (zf.hazard_score >= 60 OR vs.vulnerability_score >= 60)
    AND
    -- AND limited communication/reporting data
    (
        zf.connectivity_score  <= 40
        OR zf.reporting_score  <= 40
        OR rp.silent_high_risk = TRUE
    );

COMMENT ON VIEW silent_high_risk_zones IS
    'Zones with high hazard and limited communication data. risk_characterization is a fixed string and must not imply confirmed entrapment. Absence of communication = data uncertainty, not proof of trapped persons.';

-- ============================================================
-- VIEW 4: zone_evidence_summary
-- All evidence records associated with each zone.
-- Used by the zone evidence panel and transparency report.
-- ============================================================
CREATE OR REPLACE VIEW zone_evidence_summary AS
SELECT
    z.id                            AS zone_id,
    z.zone_code,
    e.id                            AS event_id,
    e.name                          AS event_name,

    ev.id                           AS evidence_id,
    ev.evidence_type,
    ev.source,
    ev.description,
    ev.source_url,
    ev.confidence_score,
    ev.observed_at

FROM zones z
JOIN events e
    ON z.event_id = e.id
LEFT JOIN evidence ev
    ON ev.zone_id = z.id
ORDER BY
    z.id,
    ev.observed_at DESC;

COMMENT ON VIEW zone_evidence_summary IS
    'Evidence records supporting zone risk assessments. Used for transparency and traceability in the decision-support pipeline.';

-- ============================================================
-- VIEW 5: facility_access_summary
-- Pre-computed zone-to-facility access distances and scores.
-- Used by the facility access panel and routing analysis.
-- ============================================================
CREATE OR REPLACE VIEW facility_access_summary AS
SELECT
    z.id                            AS zone_id,
    z.zone_code,
    z.event_id,

    f.id                            AS facility_id,
    f.name                          AS facility_name,
    f.facility_type,
    f.status                        AS facility_status,
    f.capacity,

    zfa.distance_km,
    zfa.estimated_travel_time_minutes,
    zfa.accessibility_score,
    zfa.road_status,
    zfa.calculated_at

FROM zone_facility_access zfa
JOIN zones z
    ON zfa.zone_id = z.id
JOIN facilities f
    ON zfa.facility_id = f.id
ORDER BY
    z.id,
    zfa.distance_km ASC;

COMMENT ON VIEW facility_access_summary IS
    'Zone-to-facility access metrics ordered by distance. Use for nearest-hospital and nearest-shelter queries.';

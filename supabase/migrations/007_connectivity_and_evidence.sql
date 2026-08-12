-- ============================================================
-- ResQVision: Migration 007 — Connectivity Status, Evidence, Predictions
-- ============================================================
-- Creates:
--   - connectivity_status: Communication/reporting availability per zone
--   - evidence: Supporting evidence records for zone risk assessments
--   - predictions: Optional future-risk forecasts (system works without these)
--
-- KEY DESIGN PRINCIPLE — CONNECTIVITY:
--   Absence of communication signals is represented as UNCERTAINTY,
--   not as proof that people are trapped. The schema enforces this through
--   column comments and the connectivity_score interpretation.
-- ============================================================

-- ============================================================
-- TABLE: connectivity_status
-- Tracks communication/reporting availability per zone.
-- CRITICAL: Low connectivity = data uncertainty, NOT entrapment evidence.
-- ============================================================
CREATE TABLE IF NOT EXISTS connectivity_status (
    id                      UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    zone_id                 UUID
                            REFERENCES zones(id) ON DELETE CASCADE,
    connectivity_score      NUMERIC     CHECK (connectivity_score BETWEEN 0 AND 100),
    report_count            INTEGER     CHECK (report_count >= 0),
    expected_report_count   INTEGER     CHECK (expected_report_count >= 0),

    -- NULL = unknown status (NOT assumed true or false)
    -- FALSE = communication signals not detected (does NOT mean people are trapped)
    communication_available BOOLEAN,

    source                  TEXT,       -- e.g. 'field_reports', 'telecom_data', 'social_media'
    observation_time        TIMESTAMPTZ,
    confidence_score        NUMERIC     CHECK (confidence_score BETWEEN 0 AND 1),
    metadata                JSONB,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE connectivity_status IS
    'Communication and reporting availability per zone. DESIGN RULE: Absence of communication is data uncertainty — NOT evidence of trapped persons. Never interpret FALSE communication_available as proof of entrapment.';
COMMENT ON COLUMN connectivity_status.communication_available IS
    'NULL=unknown, TRUE=available, FALSE=signals not detected. FALSE does NOT imply people are trapped — it means data is unavailable.';
COMMENT ON COLUMN connectivity_status.connectivity_score IS
    '0=no communication data at all, 100=full communication available. Low score = HIGH UNCERTAINTY, not confirmed danger.';
COMMENT ON COLUMN connectivity_status.report_count IS
    'Number of reports received from this zone. Lower than expected = limited data, not confirmed emergency.';

-- ============================================================
-- TABLE: evidence
-- Supporting evidence for zone risk assessments.
-- Evidence is linked to both a zone and an event for full traceability.
-- Geometry is flexible — can be a point, line, or polygon.
-- ============================================================
CREATE TABLE IF NOT EXISTS evidence (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id        UUID
                    REFERENCES events(id) ON DELETE SET NULL,
    zone_id         UUID
                    REFERENCES zones(id) ON DELETE SET NULL,
    evidence_type   TEXT        NOT NULL
                    CHECK (evidence_type IN (
                        'satellite',
                        'population',
                        'road',
                        'hospital',
                        'shelter',
                        'infrastructure',
                        'connectivity',
                        'report',
                        'model',
                        'other'
                    )),
    source          TEXT,           -- e.g. 'Sentinel-1 SAR', 'Field responder', 'OSM'
    description     TEXT,
    source_url      TEXT,           -- URL to source document or dataset
    geometry        GEOMETRY(GEOMETRY, 4326),  -- Flexible: POINT, LINESTRING, or POLYGON
    confidence_score NUMERIC        CHECK (confidence_score BETWEEN 0 AND 1),
    observed_at     TIMESTAMPTZ,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE evidence IS
    'Supporting evidence for zone risk assessments. Linked to zones and events for traceability. Geometry accepts any type (point/line/polygon).';
COMMENT ON COLUMN evidence.geometry IS
    'Optional spatial geometry. GEOMETRY type (not constrained to polygon) allows points, lines, or polygons. GIST indexed in migration 009.';
COMMENT ON COLUMN evidence.confidence_score IS
    '0.0=unreliable, 1.0=highly reliable. This is evidence reliability, not zone risk.';

-- ============================================================
-- TABLE: predictions
-- Optional future-risk forecasts per zone.
-- The system is fully operational without any prediction records.
-- Predictions are exploratory/illustrative in the MVP.
-- ============================================================
CREATE TABLE IF NOT EXISTS predictions (
    id                          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    zone_id                     UUID
                                REFERENCES zones(id) ON DELETE CASCADE,
    model_version_id            UUID
                                REFERENCES model_versions(id) ON DELETE SET NULL,
    current_risk_score          NUMERIC     CHECK (current_risk_score BETWEEN 0 AND 100),
    predicted_risk_score        NUMERIC     CHECK (predicted_risk_score BETWEEN 0 AND 100),
    prediction_horizon_hours    INTEGER     CHECK (prediction_horizon_hours > 0),
    confidence_score            NUMERIC     CHECK (confidence_score BETWEEN 0 AND 1),
    prediction_status           TEXT        NOT NULL DEFAULT 'pending'
                                CHECK (prediction_status IN ('pending', 'complete', 'failed', 'expired')),
    predicted_at                TIMESTAMPTZ,
    created_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE predictions IS
    'Optional future-risk predictions per zone. System is fully operational without prediction records. Predictions are illustrative for MVP — not operationally validated.';
COMMENT ON COLUMN predictions.predicted_risk_score IS
    'Projected risk score at prediction_horizon_hours into the future. Illustrative model output — requires expert validation before operational use.';
COMMENT ON COLUMN predictions.confidence_score IS
    'Model confidence in the prediction (0–1). Lower = less reliable. Future predictions are inherently uncertain.';

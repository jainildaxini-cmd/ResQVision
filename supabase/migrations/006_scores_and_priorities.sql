-- ============================================================
-- ResQVision: Migration 006 — Vulnerability Scores and Rescue Priorities
-- ============================================================
-- Creates:
--   - vulnerability_scores: AI-computed component + aggregate scores per zone
--   - rescue_priorities: AI-generated priority ranking per zone
--
-- CRITICAL DESIGN NOTES:
--   1. Both tables are AI-GENERATED OUTPUT.
--   2. Frontend users MUST NOT be able to write to these tables.
--   3. Backend writes exclusively via service_role (RLS enforced in migration 012).
--   4. Human corrections go through human_overrides (migration 008).
--   5. These are decision-SUPPORT outputs — NOT autonomous rescue commands.
--   6. Illustrative scoring weights are NOT scientifically validated.
-- ============================================================

-- ============================================================
-- TABLE: vulnerability_scores
-- Stores both component-level and aggregate vulnerability scores.
-- Components are stored separately to preserve scoring transparency.
-- Scores are immutable once created — new assessments create new rows.
-- ============================================================
CREATE TABLE IF NOT EXISTS vulnerability_scores (
    id                      UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    zone_id                 UUID        NOT NULL
                            REFERENCES zones(id) ON DELETE CASCADE,
    model_version_id        UUID
                            REFERENCES model_versions(id) ON DELETE SET NULL,

    -- Component scores (0–100 scale; higher = more vulnerable for that dimension)
    hazard_component        NUMERIC     CHECK (hazard_component BETWEEN 0 AND 100),
    population_component    NUMERIC     CHECK (population_component BETWEEN 0 AND 100),
    accessibility_component NUMERIC     CHECK (accessibility_component BETWEEN 0 AND 100),
    medical_access_component NUMERIC   CHECK (medical_access_component BETWEEN 0 AND 100),
    infrastructure_component NUMERIC   CHECK (infrastructure_component BETWEEN 0 AND 100),
    connectivity_component  NUMERIC     CHECK (connectivity_component BETWEEN 0 AND 100),

    -- Final aggregated vulnerability score (0–100; higher = more vulnerable)
    vulnerability_score     NUMERIC     NOT NULL
                            CHECK (vulnerability_score BETWEEN 0 AND 100),

    -- Model confidence in this score (0.0–1.0)
    confidence_score        NUMERIC     CHECK (confidence_score BETWEEN 0 AND 1),

    -- Documents how the score was calculated (for traceability)
    calculation_method      TEXT,       -- e.g. 'weighted_sum_v0.1_demo', 'ml_model_v2'

    calculated_at           TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE vulnerability_scores IS
    'AI-computed vulnerability scores per zone. Component breakdown stored for transparency. Immutable rows — new assessments create new records. NOT authoritative rescue decisions.';
COMMENT ON COLUMN vulnerability_scores.vulnerability_score IS
    'Aggregated score (0–100). Higher = more vulnerable. Illustrative weights — not scientifically validated for operational use without expert review.';
COMMENT ON COLUMN vulnerability_scores.confidence_score IS
    'Model confidence (0–1). Lower = higher uncertainty. Human verification required before operational use.';
COMMENT ON COLUMN vulnerability_scores.calculation_method IS
    'Documents the scoring method for audit and reproducibility. Critical for transparency in AI-assisted decisions.';

-- ============================================================
-- TABLE: rescue_priorities
-- AI-generated priority ranking across zones within an event.
--
-- IMPORTANT: This table ranks zones by modeled vulnerability.
-- It is a DECISION-SUPPORT TOOL for human responders.
-- It is NOT an autonomous rescue command system.
-- Human responders must verify before acting.
-- Modifications go through human_overrides, not this table.
-- ============================================================
CREATE TABLE IF NOT EXISTS rescue_priorities (
    id                      UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id                UUID        NOT NULL
                            REFERENCES events(id) ON DELETE RESTRICT,
    zone_id                 UUID        NOT NULL
                            REFERENCES zones(id) ON DELETE RESTRICT,
    vulnerability_score_id  UUID
                            REFERENCES vulnerability_scores(id) ON DELETE SET NULL,

    -- Rank within the event: 1 = highest priority zone
    priority_rank           INTEGER     CHECK (priority_rank >= 1),
    priority_level          TEXT        NOT NULL
                            CHECK (priority_level IN ('critical', 'high', 'medium', 'low')),
    priority_score          NUMERIC     CHECK (priority_score BETWEEN 0 AND 100),

    -- silent_high_risk: zone shows high hazard + high population + low communication DATA
    -- TRUE does NOT mean people are confirmed trapped. It means the zone is high-risk
    -- AND has limited communication signal — treat as a high-uncertainty situation.
    silent_high_risk        BOOLEAN     NOT NULL DEFAULT FALSE,

    -- Human-readable suggestion for responders — NOT a command
    recommended_action      TEXT,

    -- Model confidence in this priority ranking
    confidence_score        NUMERIC     CHECK (confidence_score BETWEEN 0 AND 1),

    generated_at            TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE rescue_priorities IS
    'AI-generated rescue priority ranking per zone. DECISION-SUPPORT only — not autonomous rescue commands. Human responder verification required before operational deployment.';
COMMENT ON COLUMN rescue_priorities.silent_high_risk IS
    'TRUE = high hazard + high population + limited communication DATA. This is NOT confirmation of trapped persons. It flags a high-uncertainty zone requiring prioritized reconnaissance.';
COMMENT ON COLUMN rescue_priorities.recommended_action IS
    'Human-readable suggestion (e.g. "Recommend aerial reconnaissance"). This is ADVICE, not a command. Responders exercise independent judgment.';
COMMENT ON COLUMN rescue_priorities.priority_rank IS
    'Rank within event (1 = highest priority). May change as conditions update. Not a permanent assignment.';

-- ============================================================
-- ResQVision: Migration 012 — Row Level Security (RLS)
-- ============================================================
-- SECURITY MODEL:
--
--   anon role:          NO access to any table (all denied by default)
--   authenticated role: Read-only on most tables
--                       Insert-only on zone_reports (field submissions)
--                       Insert-own on human_overrides (operator_id = auth.uid())
--                       Insert-own on audit_logs (actor_id = auth.uid())
--   service_role:       Full access — bypasses RLS entirely in Supabase
--                       Used ONLY by FastAPI backend via SUPABASE_SERVICE_ROLE_KEY
--                       NEVER expose this key to frontend code
--
-- PROTECTED TABLES (authenticated users: read-only, no write):
--   vulnerability_scores, rescue_priorities, model_versions,
--   affected_area_detections
--   AI-generated results must only be written by the backend (service_role)
--
-- PLACEHOLDER NOTE:
--   Full role-based access (operator vs. viewer vs. admin) requires a
--   user_roles table not yet implemented. See the comment at the bottom
--   of this file for the future extension pattern. Current policies use
--   auth.uid() for personal writes and auth.role() = 'authenticated'
--   for read access. This is sufficient for the SIH MVP.
--
-- RLS DOES NOT PROTECT AGAINST service_role ACCESS.
-- The service_role key must be kept on the backend server only.
-- Never include it in frontend code or commit it to version control.
-- ============================================================

-- ============================================================
-- Enable RLS on all tables
-- (service_role bypasses these policies — that is by design)
-- ============================================================
ALTER TABLE events                  ENABLE ROW LEVEL SECURITY;
ALTER TABLE study_areas             ENABLE ROW LEVEL SECURITY;
ALTER TABLE zones                   ENABLE ROW LEVEL SECURITY;
ALTER TABLE zone_features           ENABLE ROW LEVEL SECURITY;
ALTER TABLE facilities              ENABLE ROW LEVEL SECURITY;
ALTER TABLE zone_facility_access    ENABLE ROW LEVEL SECURITY;
ALTER TABLE satellite_imagery       ENABLE ROW LEVEL SECURITY;
ALTER TABLE model_versions          ENABLE ROW LEVEL SECURITY;
ALTER TABLE affected_area_detections ENABLE ROW LEVEL SECURITY;
ALTER TABLE vulnerability_scores    ENABLE ROW LEVEL SECURITY;
ALTER TABLE rescue_priorities       ENABLE ROW LEVEL SECURITY;
ALTER TABLE connectivity_status     ENABLE ROW LEVEL SECURITY;
ALTER TABLE evidence                ENABLE ROW LEVEL SECURITY;
ALTER TABLE predictions             ENABLE ROW LEVEL SECURITY;
ALTER TABLE zone_reports            ENABLE ROW LEVEL SECURITY;
ALTER TABLE generated_reports       ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs              ENABLE ROW LEVEL SECURITY;
ALTER TABLE human_overrides         ENABLE ROW LEVEL SECURITY;

-- ============================================================
-- EVENTS — Read-only for authenticated users
-- Writes: service_role only (backend creates/closes events)
-- ============================================================
CREATE POLICY events_authenticated_select ON events
    FOR SELECT
    TO authenticated
    USING (true);
-- No INSERT/UPDATE/DELETE policy for authenticated = denied

-- ============================================================
-- STUDY AREAS — Read-only for authenticated users
-- ============================================================
CREATE POLICY study_areas_authenticated_select ON study_areas
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- ZONES — Read-only for authenticated users
-- ============================================================
CREATE POLICY zones_authenticated_select ON zones
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- ZONE FEATURES — Read-only for authenticated users
-- AI/pipeline writes via service_role only
-- ============================================================
CREATE POLICY zone_features_authenticated_select ON zone_features
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- FACILITIES — Read-only for authenticated users
-- Future: authorized operators may add field-discovered facilities
-- ============================================================
CREATE POLICY facilities_authenticated_select ON facilities
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- ZONE FACILITY ACCESS — Read-only for authenticated users
-- ============================================================
CREATE POLICY zone_facility_access_authenticated_select ON zone_facility_access
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- SATELLITE IMAGERY — Read-only for authenticated users
-- ============================================================
CREATE POLICY satellite_imagery_authenticated_select ON satellite_imagery
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- MODEL VERSIONS — Read-only for authenticated users
-- AI model registry must NOT be modifiable by any frontend user
-- ============================================================
CREATE POLICY model_versions_authenticated_select ON model_versions
    FOR SELECT
    TO authenticated
    USING (true);
-- No write policies: only service_role can register model versions

-- ============================================================
-- AFFECTED AREA DETECTIONS — Read-only for authenticated users
-- AI-generated results: frontend users must never write these
-- ============================================================
CREATE POLICY affected_area_detections_authenticated_select ON affected_area_detections
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- VULNERABILITY SCORES — Read-only for authenticated users
-- AI-generated: frontend must read but NEVER write
-- Human corrections go through human_overrides
-- ============================================================
CREATE POLICY vulnerability_scores_authenticated_select ON vulnerability_scores
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- RESCUE PRIORITIES — Read-only for authenticated users
-- AI-generated: frontend must read but NEVER write
-- Human corrections go through human_overrides
-- ============================================================
CREATE POLICY rescue_priorities_authenticated_select ON rescue_priorities
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- CONNECTIVITY STATUS — Read-only for authenticated users
-- ============================================================
CREATE POLICY connectivity_status_authenticated_select ON connectivity_status
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- EVIDENCE — Read-only for authenticated users
-- ============================================================
CREATE POLICY evidence_authenticated_select ON evidence
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- PREDICTIONS — Read-only for authenticated users
-- ============================================================
CREATE POLICY predictions_authenticated_select ON predictions
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- ZONE REPORTS — Read for all authenticated; Insert for authenticated
-- Field responders can submit reports. No UPDATE or DELETE.
-- ============================================================
CREATE POLICY zone_reports_authenticated_select ON zone_reports
    FOR SELECT
    TO authenticated
    USING (true);

-- Any authenticated user can submit a report (field submission)
-- No personal identity is stored in the report itself
CREATE POLICY zone_reports_authenticated_insert ON zone_reports
    FOR INSERT
    TO authenticated
    WITH CHECK (true);

-- UPDATE and DELETE: denied for authenticated — reports are append-only
-- Only service_role can verify/update report status

-- ============================================================
-- GENERATED REPORTS — Read-only for authenticated users
-- ============================================================
CREATE POLICY generated_reports_authenticated_select ON generated_reports
    FOR SELECT
    TO authenticated
    USING (true);

-- ============================================================
-- AUDIT LOGS — Insert-only for authenticated users
-- Normal users CANNOT read audit logs (no SELECT policy)
-- admin/service_role reads via service_role bypass
-- actor_id must equal auth.uid() — no spoofing other actors
-- ============================================================
CREATE POLICY audit_logs_authenticated_insert ON audit_logs
    FOR INSERT
    TO authenticated
    WITH CHECK (
        actor_id = auth.uid()
        -- actor_type constraint is enforced by the CHECK constraint on the table
    );
-- NO SELECT policy for 'authenticated' = audit logs not readable by normal users
-- service_role bypasses RLS and can read all audit logs for admin review

-- ============================================================
-- HUMAN OVERRIDES — Authenticated users can insert their own overrides
--
-- Security requirements enforced here:
--   1. operator_id MUST equal auth.uid() (prevents impersonation)
--   2. reason MUST be non-null and non-blank (mandatory justification)
--   3. No UPDATE or DELETE — overrides are permanent audit records
--
-- Future: add a check that the user has an 'operator' role
-- ============================================================
CREATE POLICY human_overrides_authenticated_select ON human_overrides
    FOR SELECT
    TO authenticated
    USING (true);

CREATE POLICY human_overrides_authenticated_insert ON human_overrides
    FOR INSERT
    TO authenticated
    WITH CHECK (
        operator_id = auth.uid()                        -- Operator can only submit with their own ID
        AND reason IS NOT NULL                          -- Reason is mandatory
        AND length(trim(reason)) > 10                  -- Reason must be substantive (>10 chars)
    );

-- No UPDATE or DELETE policy = overrides are immutable for authenticated users

-- ============================================================
-- FUTURE EXTENSION: Role-Based Access Control
-- ============================================================
-- When a user_roles table is implemented, replace the write policies
-- with role checks. Example pattern:
--
-- CREATE POLICY facilities_operator_insert ON facilities
--     FOR INSERT TO authenticated
--     WITH CHECK (
--         EXISTS (
--             SELECT 1 FROM user_roles
--             WHERE user_id = auth.uid()
--             AND role IN ('operator', 'admin')
--         )
--     );
--
-- This MVP uses service_role for all backend writes. Frontend is read-only
-- except for zone_reports (field submissions) and human_overrides.
-- ============================================================

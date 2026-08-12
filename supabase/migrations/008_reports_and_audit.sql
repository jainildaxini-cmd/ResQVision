-- ============================================================
-- ResQVision: Migration 008 — Reports, Audit Logs, Human Overrides
-- ============================================================
-- Creates:
--   - zone_reports: Field observations and automated reports per zone
--   - generated_reports: AI/system-generated documents (file refs only)
--   - audit_logs: Append-only audit trail of significant actions
--   - human_overrides: Authorized human corrections to AI priorities
--
-- DESIGN NOTES:
--   - audit_logs: INSERT-only via RLS. No UPDATE or DELETE.
--   - human_overrides: reason is NOT NULL — no override without justification.
--   - No personal information is stored in any of these tables.
-- ============================================================

-- ============================================================
-- TABLE: zone_reports
-- Field observations, automated sensor readings, and external reports.
-- Reports do NOT store personal information.
-- Append-only from the user perspective (no UPDATE/DELETE via RLS).
-- ============================================================
CREATE TABLE IF NOT EXISTS zone_reports (
    id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    zone_id             UUID
                        REFERENCES zones(id) ON DELETE SET NULL,
    source_type         TEXT
                        CHECK (source_type IN (
                            'field_responder',
                            'satellite',
                            'social_media',
                            'ngo',
                            'government',
                            'automated',
                            'other'
                        )),
    description         TEXT,
    report_status       TEXT        NOT NULL DEFAULT 'pending'
                        CHECK (report_status IN ('pending', 'verified', 'rejected', 'superseded')),
    reported_at         TIMESTAMPTZ,
    verified            BOOLEAN     NOT NULL DEFAULT FALSE,
    verification_notes  TEXT,
    location            GEOMETRY(POINT, 4326),   -- Optional: where the reporter is/was
    metadata            JSONB,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE zone_reports IS
    'Field reports and observations for zones. No personal information stored. Append-only for users.';
COMMENT ON COLUMN zone_reports.source_type IS
    'The type of source (not the identity). Responder identity is NOT stored here.';
COMMENT ON COLUMN zone_reports.location IS
    'Optional geolocation of the report origin. POINT in WGS84.';

-- ============================================================
-- TABLE: generated_reports
-- System- or AI-generated documents (situation reports, summaries).
-- Files are stored in Supabase Storage bucket "generated-reports".
-- file_url is a reference only — no document blobs in PostgreSQL.
-- ============================================================
CREATE TABLE IF NOT EXISTS generated_reports (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id        UUID
                    REFERENCES events(id) ON DELETE SET NULL,
    report_type     TEXT
                    CHECK (report_type IN (
                        'situation_report',
                        'priority_summary',
                        'zone_assessment',
                        'executive_brief',
                        'other'
                    )),
    title           TEXT,
    summary         TEXT,
    file_url        TEXT,           -- Reference to Supabase Storage. NOT a file blob.
    generated_by    TEXT,           -- 'system' or anonymized role label. No personal IDs.
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE generated_reports IS
    'AI/system-generated report documents. file_url references Supabase Storage bucket "generated-reports". No document content stored in PostgreSQL.';
COMMENT ON COLUMN generated_reports.generated_by IS
    '"system" for automated generation, or anonymized role label. Personal identity NOT stored here.';

-- ============================================================
-- TABLE: audit_logs
-- Append-only audit trail of significant system actions.
-- RLS in migration 012 enforces INSERT-only for authenticated users.
-- Only service_role and admin can read audit logs.
-- actor_id stores auth.users UUID but as plain UUID (no FK) for flexibility.
-- ============================================================
CREATE TABLE IF NOT EXISTS audit_logs (
    id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id    UUID
                REFERENCES events(id) ON DELETE SET NULL,
    zone_id     UUID
                REFERENCES zones(id) ON DELETE SET NULL,
    action      TEXT        NOT NULL,   -- e.g. 'priority_generated', 'override_applied', 'zone_assessed'
    actor_type  TEXT
                CHECK (actor_type IN ('system', 'backend', 'operator', 'admin')),
    actor_id    UUID,                   -- auth.users UUID. No FK — stays flexible across auth changes.
    old_data    JSONB,                  -- State before the action (for UPDATE/DELETE tracking)
    new_data    JSONB,                  -- State after the action
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
    -- No updated_at: audit logs are immutable once created
);

COMMENT ON TABLE audit_logs IS
    'Append-only audit trail. RLS enforces INSERT-only for authenticated users. No UPDATE or DELETE. admin/service_role can read.';
COMMENT ON COLUMN audit_logs.actor_id IS
    'auth.users UUID of the actor. Stored as plain UUID without FK to stay flexible across authentication model changes.';
COMMENT ON COLUMN audit_logs.action IS
    'Action identifier, e.g.: priorities_generated, override_applied, zone_assessed, satellite_processed.';

-- ============================================================
-- TABLE: human_overrides
-- Human responder corrections to AI-generated priority rankings.
-- reason is NOT NULL: no override is allowed without a justification.
-- operator_id must match auth.uid() (enforced by RLS in migration 012).
-- This table is a permanent record — no UPDATE or DELETE allowed.
-- ============================================================
CREATE TABLE IF NOT EXISTS human_overrides (
    id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id            UUID
                        REFERENCES events(id) ON DELETE SET NULL,
    zone_id             UUID
                        REFERENCES zones(id) ON DELETE SET NULL,
    original_priority   TEXT
                        CHECK (original_priority IN ('critical', 'high', 'medium', 'low')),
    new_priority        TEXT
                        CHECK (new_priority IN ('critical', 'high', 'medium', 'low')),
    reason              TEXT        NOT NULL,   -- MANDATORY: no override without justification
    operator_id         UUID,                   -- auth.users UUID of the authorized operator
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
    -- No updated_at: overrides are immutable audit records
);

COMMENT ON TABLE human_overrides IS
    'Human responder corrections to AI-generated priorities. reason is mandatory. operator_id must match auth.uid() (RLS enforced). Immutable — no UPDATE/DELETE.';
COMMENT ON COLUMN human_overrides.reason IS
    'MANDATORY justification for the override. Cannot be NULL or blank. Ensures accountability in the human-in-the-loop operation.';
COMMENT ON COLUMN human_overrides.operator_id IS
    'auth.users UUID of the operator making the override. Verified by RLS policy: operator_id = auth.uid().';

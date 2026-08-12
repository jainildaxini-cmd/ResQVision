-- ============================================================
-- ResQVision — Seed Data Reset Script
-- ============================================================
-- WARNING: This permanently deletes all seed data.
-- Run ONLY in development. NEVER run in production.
-- After running this, re-run 013_seed_data.sql to restore seed data.
-- ============================================================

DO $$
BEGIN
    RAISE NOTICE '[RESET] Deleting ResQVision seed data...';

    -- Delete in reverse FK dependency order
    DELETE FROM predictions
    WHERE zone_id IN (
        SELECT id FROM zones WHERE event_id = '11111111-0000-4000-a000-000000000001'
    );

    DELETE FROM zone_reports
    WHERE zone_id IN (
        SELECT id FROM zones WHERE event_id = '11111111-0000-4000-a000-000000000001'
    );

    DELETE FROM generated_reports
    WHERE event_id = '11111111-0000-4000-a000-000000000001';

    DELETE FROM human_overrides
    WHERE event_id = '11111111-0000-4000-a000-000000000001';

    DELETE FROM audit_logs
    WHERE event_id = '11111111-0000-4000-a000-000000000001';

    DELETE FROM evidence
    WHERE event_id = '11111111-0000-4000-a000-000000000001';

    DELETE FROM connectivity_status
    WHERE zone_id IN (
        SELECT id FROM zones WHERE event_id = '11111111-0000-4000-a000-000000000001'
    );

    DELETE FROM rescue_priorities
    WHERE event_id = '11111111-0000-4000-a000-000000000001';

    DELETE FROM vulnerability_scores
    WHERE zone_id IN (
        SELECT id FROM zones WHERE event_id = '11111111-0000-4000-a000-000000000001'
    );

    DELETE FROM zone_facility_access
    WHERE zone_id IN (
        SELECT id FROM zones WHERE event_id = '11111111-0000-4000-a000-000000000001'
    );

    DELETE FROM facilities
    WHERE event_id = '11111111-0000-4000-a000-000000000001';

    DELETE FROM affected_area_detections
    WHERE event_id = '11111111-0000-4000-a000-000000000001';

    DELETE FROM satellite_imagery
    WHERE event_id = '11111111-0000-4000-a000-000000000001';

    DELETE FROM zone_features
    WHERE zone_id IN (
        SELECT id FROM zones WHERE event_id = '11111111-0000-4000-a000-000000000001'
    );

    DELETE FROM zones
    WHERE event_id = '11111111-0000-4000-a000-000000000001';

    DELETE FROM study_areas
    WHERE event_id = '11111111-0000-4000-a000-000000000001';

    DELETE FROM model_versions
    WHERE id = '33333333-0000-4000-a000-000000000001';

    DELETE FROM events
    WHERE id = '11111111-0000-4000-a000-000000000001';

    RAISE NOTICE '[RESET] Seed data deleted. Run 013_seed_data.sql to restore.';
END $$;

-- ============================================================
-- ResQVision — SQL Validation Test Queries
-- Supabase SQL Editor Compatible (no psql backslash commands)
-- ============================================================
-- HOW TO USE:
--   Paste this entire file into Supabase SQL Editor and click Run.
--   All 17 tests produce a single result table with columns:
--     test_id  | test_name | result | detail
--
-- PASS criteria are defined per-test in each CTE.
-- A result of FAIL shows a detail string explaining what went wrong.
--
-- Deterministic seed UUIDs (from 013_seed_data.sql):
--   Event  : 11111111-0000-4000-a000-000000000001
--   Z001   : a1a1a1a1-0000-4000-a000-000000000001
--   Z004   : a4a4a4a4-0000-4000-a000-000000000004
--   Model  : 33333333-0000-4000-a000-000000000001
-- ============================================================

WITH

-- ============================================================
-- SEED UUID CONSTANTS
-- Defined once here, referenced by name throughout via sub-selects.
-- No psql \set needed — pure SQL.
-- ============================================================
seed AS (
    SELECT
        '11111111-0000-4000-a000-000000000001'::UUID AS event_id,
        'a1a1a1a1-0000-4000-a000-000000000001'::UUID AS z1_id,
        'a2a2a2a2-0000-4000-a000-000000000002'::UUID AS z2_id,
        'a3a3a3a3-0000-4000-a000-000000000003'::UUID AS z3_id,
        'a4a4a4a4-0000-4000-a000-000000000004'::UUID AS z4_id,
        'a5a5a5a5-0000-4000-a000-000000000005'::UUID AS z5_id,
        'a6a6a6a6-0000-4000-a000-000000000006'::UUID AS z6_id,
        'a7a7a7a7-0000-4000-a000-000000000007'::UUID AS z7_id
),

-- ============================================================
-- TEST 1: All events — expect exactly 1 row
-- ============================================================
t01 AS (
    SELECT COUNT(*) AS event_count FROM events
),
r01 AS (
    SELECT
        1                                                   AS test_id,
        'TEST 01: Seed event exists'                        AS test_name,
        CASE WHEN event_count >= 1 THEN 'PASS' ELSE 'FAIL' END AS result,
        'Found ' || event_count || ' event(s). Expected >= 1.'  AS detail
    FROM t01
),

-- ============================================================
-- TEST 2: Zones for the seed event — expect exactly 7 rows
-- ============================================================
t02 AS (
    SELECT COUNT(*) AS zone_count
    FROM zones
    WHERE event_id = (SELECT event_id FROM seed)
),
r02 AS (
    SELECT
        2,
        'TEST 02: 7 zones exist for seed event',
        CASE WHEN zone_count = 7 THEN 'PASS' ELSE 'FAIL' END,
        'Found ' || zone_count || ' zone(s). Expected 7 (Z001–Z007).'
    FROM t02
),

-- ============================================================
-- TEST 3: Rescue priorities ordered correctly
-- Expect: Z004 rank 1, Z001 rank 2 (top two are critical + silent_high_risk)
-- ============================================================
t03_rank1 AS (
    SELECT z.zone_code, rp.priority_rank, rp.silent_high_risk
    FROM rescue_priorities rp
    JOIN zones z ON rp.zone_id = z.id
    WHERE rp.event_id = (SELECT event_id FROM seed)
    ORDER BY rp.priority_rank ASC
    LIMIT 1
),
r03 AS (
    SELECT
        3,
        'TEST 03: Z004 is rank-1 priority (critical + silent)',
        CASE
            WHEN zone_code = 'Z004'
             AND priority_rank = 1
             AND silent_high_risk = TRUE
            THEN 'PASS'
            ELSE 'FAIL'
        END,
        'Rank-1 zone is "' || COALESCE(zone_code, 'NULL')
            || '", silent_high_risk=' || COALESCE(silent_high_risk::TEXT, 'NULL')
            || '. Expected Z004/true.'
    FROM t03_rank1
),

-- ============================================================
-- TEST 4: get_zone_risk_overview function for Z004
-- Expect: vulnerability_score=89, priority_level='critical', silent_high_risk=true
-- ============================================================
t04 AS (
    SELECT vulnerability_score, priority_level, silent_high_risk
    FROM get_zone_risk_overview((SELECT z4_id FROM seed))
),
r04 AS (
    SELECT
        4,
        'TEST 04: get_zone_risk_overview(Z004) returns correct values',
        CASE
            WHEN vulnerability_score = 89
             AND priority_level = 'critical'
             AND silent_high_risk = TRUE
            THEN 'PASS'
            ELSE 'FAIL'
        END,
        'vulnerability_score=' || COALESCE(vulnerability_score::TEXT, 'NULL')
            || ', priority_level=' || COALESCE(priority_level, 'NULL')
            || ', silent_high_risk=' || COALESCE(silent_high_risk::TEXT, 'NULL')
            || '. Expected 89/critical/true.'
    FROM t04
),

-- ============================================================
-- TEST 5: get_silent_high_risk_zones returns >= 2 zones
-- Expect: at least Z004 and Z001
-- ============================================================
t05 AS (
    SELECT COUNT(*) AS silent_count
    FROM get_silent_high_risk_zones((SELECT event_id FROM seed))
),
r05 AS (
    SELECT
        5,
        'TEST 05: Silent high-risk zones — at least 2 found',
        CASE WHEN silent_count >= 2 THEN 'PASS' ELSE 'FAIL' END,
        'Found ' || silent_count || ' silent high-risk zone(s). Expected >= 2 (Z004, Z001).'
    FROM t05
),

-- ============================================================
-- TEST 6: get_zone_evidence(Z004) returns >= 2 evidence records
-- ============================================================
t06 AS (
    SELECT COUNT(*) AS evidence_count
    FROM get_zone_evidence((SELECT z4_id FROM seed))
),
r06 AS (
    SELECT
        6,
        'TEST 06: Evidence records for Z004 — at least 2',
        CASE WHEN evidence_count >= 2 THEN 'PASS' ELSE 'FAIL' END,
        'Found ' || evidence_count || ' evidence record(s). Expected >= 2 (satellite + connectivity).'
    FROM t06
),

-- ============================================================
-- TEST 7: Nearest hospitals to Z004 — all routes blocked
-- Expect: all zone_facility_access rows for Z004+hospital have road_status='blocked'
-- ============================================================
t07 AS (
    SELECT
        COUNT(*) AS total,
        COUNT(*) FILTER (WHERE zfa.road_status = 'blocked') AS blocked
    FROM zone_facility_access zfa
    JOIN facilities f ON zfa.facility_id = f.id
    WHERE zfa.zone_id = (SELECT z4_id FROM seed)
      AND f.facility_type = 'hospital'
),
r07 AS (
    SELECT
        7,
        'TEST 07: All hospital routes from Z004 are blocked',
        CASE
            WHEN total > 0 AND total = blocked THEN 'PASS'
            WHEN total = 0                     THEN 'FAIL'
            ELSE                                    'FAIL'
        END,
        total || ' hospital route(s) found, '
            || blocked || ' marked blocked. Expected all blocked.'
    FROM t07
),

-- ============================================================
-- TEST 8: Shelter access records exist for Z004
-- Expect: at least 1 shelter access record (all with blocked road status)
-- ============================================================
t08 AS (
    SELECT COUNT(*) AS shelter_count
    FROM zone_facility_access zfa
    JOIN facilities f ON zfa.facility_id = f.id
    WHERE zfa.zone_id = (SELECT z4_id FROM seed)
      AND f.facility_type = 'shelter'
),
r08 AS (
    SELECT
        8,
        'TEST 08: Shelter access records exist for Z004',
        CASE WHEN shelter_count >= 1 THEN 'PASS' ELSE 'FAIL' END,
        'Found ' || shelter_count || ' shelter access record(s). Expected >= 1.'
    FROM t08
),

-- ============================================================
-- TEST 9: Satellite imagery — exactly 2 records for seed event
-- ============================================================
t09 AS (
    SELECT COUNT(*) AS sat_count
    FROM satellite_imagery
    WHERE event_id = (SELECT event_id FROM seed)
),
r09 AS (
    SELECT
        9,
        'TEST 09: 2 satellite imagery records for seed event',
        CASE WHEN sat_count = 2 THEN 'PASS' ELSE 'FAIL' END,
        'Found ' || sat_count || ' satellite record(s). Expected 2 (Sentinel-1A + RESOURCESAT-2A).'
    FROM t09
),

-- ============================================================
-- TEST 10: Vulnerability score for Z001
-- Expect: vulnerability_score=82, confidence_score=0.78
-- ============================================================
t10 AS (
    SELECT vulnerability_score, confidence_score
    FROM vulnerability_scores
    WHERE zone_id = (SELECT z1_id FROM seed)
    ORDER BY created_at DESC
    LIMIT 1
),
r10 AS (
    SELECT
        10,
        'TEST 10: Z001 vulnerability_score=82, confidence=0.78',
        CASE
            WHEN vulnerability_score = 82
             AND confidence_score = 0.78
            THEN 'PASS'
            ELSE 'FAIL'
        END,
        'vulnerability_score=' || COALESCE(vulnerability_score::TEXT, 'NULL')
            || ', confidence=' || COALESCE(confidence_score::TEXT, 'NULL')
            || '. Expected 82 / 0.78.'
    FROM t10
),

-- ============================================================
-- TEST 11: Prediction for Z004
-- Expect: predicted_risk_score=93, prediction_horizon_hours=6
-- ============================================================
t11 AS (
    SELECT predicted_risk_score, prediction_horizon_hours
    FROM predictions
    WHERE zone_id = (SELECT z4_id FROM seed)
    ORDER BY created_at DESC
    LIMIT 1
),
r11 AS (
    SELECT
        11,
        'TEST 11: Z004 prediction — score=93, horizon=6h',
        CASE
            WHEN predicted_risk_score = 93
             AND prediction_horizon_hours = 6
            THEN 'PASS'
            ELSE 'FAIL'
        END,
        'predicted_risk_score=' || COALESCE(predicted_risk_score::TEXT, 'NULL')
            || ', horizon=' || COALESCE(prediction_horizon_hours::TEXT, 'NULL')
            || 'h. Expected 93 / 6.'
    FROM t11
),

-- ============================================================
-- TEST 12: Human overrides — exactly 1 for seed event
-- Expect: Z003 medium → high
-- ============================================================
t12 AS (
    SELECT
        COUNT(*) AS override_count,
        MAX(ho.original_priority) AS orig,
        MAX(ho.new_priority)      AS new_p,
        MAX(z.zone_code)          AS zone_code
    FROM human_overrides ho
    LEFT JOIN zones z ON ho.zone_id = z.id
    WHERE ho.event_id = (SELECT event_id FROM seed)
),
r12 AS (
    SELECT
        12,
        'TEST 12: 1 human override — Z003 medium→high',
        CASE
            WHEN override_count = 1
             AND zone_code = 'Z003'
             AND orig = 'medium'
             AND new_p = 'high'
            THEN 'PASS'
            ELSE 'FAIL'
        END,
        override_count || ' override(s). zone=' || COALESCE(zone_code, 'NULL')
            || ', ' || COALESCE(orig, 'NULL') || '→' || COALESCE(new_p, 'NULL')
            || '. Expected 1 / Z003 / medium→high.'
    FROM t12
),

-- ============================================================
-- TEST 13: Score range integrity — all counts must be 0
-- Four sub-checks bundled into one PASS/FAIL:
--   a) vulnerability_scores out of range
--   b) rescue_priorities score out of range
--   c) zone_features hazard_score out of range
--   d) affected_area_detections confidence out of range
-- ============================================================
t13 AS (
    SELECT
        -- a: vulnerability_scores
        (SELECT COUNT(*) FROM vulnerability_scores
         WHERE vulnerability_score NOT BETWEEN 0 AND 100
            OR (confidence_score IS NOT NULL AND confidence_score NOT BETWEEN 0 AND 1)
        ) AS vs_bad,
        -- b: rescue_priorities (operator precedence fix: wrap second condition)
        (SELECT COUNT(*) FROM rescue_priorities
         WHERE (priority_score IS NOT NULL AND priority_score NOT BETWEEN 0 AND 100)
            OR (confidence_score IS NOT NULL AND confidence_score NOT BETWEEN 0 AND 1)
        ) AS rp_bad,
        -- c: zone_features
        (SELECT COUNT(*) FROM zone_features
         WHERE hazard_score IS NOT NULL AND hazard_score NOT BETWEEN 0 AND 100
        ) AS zf_bad,
        -- d: affected_area_detections
        (SELECT COUNT(*) FROM affected_area_detections
         WHERE confidence_score IS NOT NULL AND confidence_score NOT BETWEEN 0 AND 1
        ) AS det_bad
),
r13 AS (
    SELECT
        13,
        'TEST 13: Score range integrity (all 0 violations)',
        CASE
            WHEN vs_bad = 0 AND rp_bad = 0 AND zf_bad = 0 AND det_bad = 0
            THEN 'PASS'
            ELSE 'FAIL'
        END,
        'vs_bad=' || vs_bad
            || ', rp_bad=' || rp_bad
            || ', zf_bad=' || zf_bad
            || ', det_bad=' || det_bad
            || '. All must be 0.'
    FROM t13
),

-- ============================================================
-- TEST 14: Foreign key integrity — all orphan counts must be 0
-- ============================================================
t14 AS (
    SELECT
        (SELECT COUNT(*) FROM zones z
         LEFT JOIN events e ON z.event_id = e.id WHERE e.id IS NULL
        ) AS orphan_zones,
        (SELECT COUNT(*) FROM zone_features zf
         LEFT JOIN zones z ON zf.zone_id = z.id WHERE z.id IS NULL
        ) AS orphan_features,
        (SELECT COUNT(*) FROM rescue_priorities rp
         LEFT JOIN zones z ON rp.zone_id = z.id WHERE z.id IS NULL
        ) AS orphan_priorities,
        (SELECT COUNT(*) FROM vulnerability_scores vs
         LEFT JOIN zones z ON vs.zone_id = z.id WHERE z.id IS NULL
        ) AS orphan_scores
),
r14 AS (
    SELECT
        14,
        'TEST 14: FK integrity — no orphaned rows',
        CASE
            WHEN orphan_zones = 0
             AND orphan_features = 0
             AND orphan_priorities = 0
             AND orphan_scores = 0
            THEN 'PASS'
            ELSE 'FAIL'
        END,
        'orphan_zones=' || orphan_zones
            || ', orphan_features=' || orphan_features
            || ', orphan_priorities=' || orphan_priorities
            || ', orphan_scores=' || orphan_scores
            || '. All must be 0.'
    FROM t14
),

-- ============================================================
-- TEST 15a: All zone geometries are valid (ST_IsValid)
-- ============================================================
t15a AS (
    SELECT COUNT(*) AS invalid_zones FROM zones WHERE NOT ST_IsValid(geometry)
),
r15a AS (
    SELECT
        15,
        'TEST 15a: All zone geometries are valid (PostGIS)',
        CASE WHEN invalid_zones = 0 THEN 'PASS' ELSE 'FAIL' END,
        'Invalid zone geometries: ' || invalid_zones || '. Expected 0.'
    FROM t15a
),

-- ============================================================
-- TEST 15b: All study area geometries are valid
-- ============================================================
t15b AS (
    SELECT COUNT(*) AS invalid_areas FROM study_areas WHERE NOT ST_IsValid(geometry)
),
r15b AS (
    SELECT
        15,
        'TEST 15b: All study area geometries are valid (PostGIS)',
        CASE WHEN invalid_areas = 0 THEN 'PASS' ELSE 'FAIL' END,
        'Invalid study area geometries: ' || invalid_areas || '. Expected 0.'
    FROM t15b
),

-- ============================================================
-- TEST 15c: All zones overlap their study area (ST_Intersects)
-- ============================================================
t15c AS (
    SELECT COUNT(*) AS non_overlapping
    FROM zones z
    JOIN study_areas sa ON z.study_area_id = sa.id
    WHERE NOT ST_Intersects(z.geometry, sa.geometry)
),
r15c AS (
    SELECT
        15,
        'TEST 15c: All zones intersect their study area (PostGIS)',
        CASE WHEN non_overlapping = 0 THEN 'PASS' ELSE 'FAIL' END,
        'Non-overlapping zone/area pairs: ' || non_overlapping || '. Expected 0.'
    FROM t15c
),

-- ============================================================
-- TEST 15d: Affected area detection geometry is valid
-- ============================================================
t15d AS (
    SELECT COUNT(*) AS invalid_det
    FROM affected_area_detections
    WHERE affected_area_geometry IS NOT NULL
      AND NOT ST_IsValid(affected_area_geometry)
),
r15d AS (
    SELECT
        15,
        'TEST 15d: Affected area detection geometry is valid (PostGIS)',
        CASE WHEN invalid_det = 0 THEN 'PASS' ELSE 'FAIL' END,
        'Invalid detection geometries: ' || invalid_det || '. Expected 0.'
    FROM t15d
),

-- ============================================================
-- TEST 15e: ST_DWithin — at least 1 zone within 5km of any hospital
-- ============================================================
t15e AS (
    SELECT COUNT(DISTINCT z.id) AS zones_near_hospital
    FROM zones z
    CROSS JOIN facilities f
    WHERE f.facility_type = 'hospital'
      AND ST_DWithin(
            ST_Transform(z.geometry::geometry, 3857),
            ST_Transform(f.geometry::geometry, 3857),
            5000
          )
),
r15e AS (
    SELECT
        15,
        'TEST 15e: ST_DWithin — zones within 5km of a hospital',
        CASE WHEN zones_near_hospital >= 1 THEN 'PASS' ELSE 'FAIL' END,
        'Zones within 5km of any hospital: ' || zones_near_hospital || '. Expected >= 1.'
    FROM t15e
),

-- ============================================================
-- TEST 16a: zone_risk_overview view — returns 7 rows for seed event
-- ============================================================
t16a AS (
    SELECT COUNT(*) AS row_count
    FROM zone_risk_overview
    WHERE event_id = (SELECT event_id FROM seed)
),
r16a AS (
    SELECT
        16,
        'TEST 16a: zone_risk_overview view — 7 rows',
        CASE WHEN row_count = 7 THEN 'PASS' ELSE 'FAIL' END,
        'View returned ' || row_count || ' row(s). Expected 7.'
    FROM t16a
),

-- ============================================================
-- TEST 16b: top_rescue_priorities view — returns rows for seed event
-- ============================================================
t16b AS (
    SELECT COUNT(*) AS row_count
    FROM top_rescue_priorities
    WHERE event_id = (SELECT event_id FROM seed)
),
r16b AS (
    SELECT
        16,
        'TEST 16b: top_rescue_priorities view — returns rows',
        CASE WHEN row_count >= 1 THEN 'PASS' ELSE 'FAIL' END,
        'View returned ' || row_count || ' row(s). Expected >= 1.'
    FROM t16b
),

-- ============================================================
-- TEST 16c: silent_high_risk_zones view — returns >= 1 zone
-- and risk_characterization is the safe fixed string
-- ============================================================
t16c AS (
    SELECT
        COUNT(*) AS row_count,
        COUNT(*) FILTER (
            WHERE risk_characterization = 'high-risk zone with limited communication data'
        ) AS safe_label_count
    FROM silent_high_risk_zones
    WHERE event_id = (SELECT event_id FROM seed)
),
r16c AS (
    SELECT
        16,
        'TEST 16c: silent_high_risk_zones — rows exist + safe label',
        CASE
            WHEN row_count >= 1 AND row_count = safe_label_count
            THEN 'PASS'
            ELSE 'FAIL'
        END,
        row_count || ' row(s), '
            || safe_label_count || ' with correct safe label. Expected all rows to have safe label.'
    FROM t16c
),

-- ============================================================
-- TEST 16d: zone_evidence_summary view — returns rows for seed event
-- ============================================================
t16d AS (
    SELECT COUNT(*) AS row_count
    FROM zone_evidence_summary
    WHERE event_id = (SELECT event_id FROM seed)
),
r16d AS (
    SELECT
        16,
        'TEST 16d: zone_evidence_summary view — returns rows',
        CASE WHEN row_count >= 1 THEN 'PASS' ELSE 'FAIL' END,
        'View returned ' || row_count || ' row(s). Expected >= 1.'
    FROM t16d
),

-- ============================================================
-- TEST 16e: facility_access_summary view — returns rows for seed event
-- ============================================================
t16e AS (
    SELECT COUNT(*) AS row_count
    FROM facility_access_summary
    WHERE event_id = (SELECT event_id FROM seed)
),
r16e AS (
    SELECT
        16,
        'TEST 16e: facility_access_summary view — returns rows',
        CASE WHEN row_count >= 1 THEN 'PASS' ELSE 'FAIL' END,
        'View returned ' || row_count || ' row(s). Expected >= 1.'
    FROM t16e
),

-- ============================================================
-- TEST 17: RLS is enabled on critical tables
-- Checks pg_tables.rowsecurity = true for 8 key tables
-- ============================================================
t17 AS (
    SELECT COUNT(*) AS rls_on_count
    FROM pg_tables
    WHERE schemaname = 'public'
      AND tablename IN (
          'events', 'zones', 'vulnerability_scores', 'rescue_priorities',
          'model_versions', 'affected_area_detections', 'human_overrides', 'audit_logs'
      )
      AND rowsecurity = TRUE
),
r17 AS (
    SELECT
        17,
        'TEST 17: RLS enabled on 8 critical tables',
        CASE WHEN rls_on_count = 8 THEN 'PASS' ELSE 'FAIL' END,
        rls_on_count || '/8 tables have RLS enabled. Expected 8.'
    FROM t17
)

-- ============================================================
-- FINAL RESULT — all 21 test rows in one result set
-- ============================================================
SELECT test_id, test_name, result, detail FROM r01
UNION ALL SELECT * FROM r02
UNION ALL SELECT * FROM r03
UNION ALL SELECT * FROM r04
UNION ALL SELECT * FROM r05
UNION ALL SELECT * FROM r06
UNION ALL SELECT * FROM r07
UNION ALL SELECT * FROM r08
UNION ALL SELECT * FROM r09
UNION ALL SELECT * FROM r10
UNION ALL SELECT * FROM r11
UNION ALL SELECT * FROM r12
UNION ALL SELECT * FROM r13
UNION ALL SELECT * FROM r14
UNION ALL SELECT * FROM r15a
UNION ALL SELECT * FROM r15b
UNION ALL SELECT * FROM r15c
UNION ALL SELECT * FROM r15d
UNION ALL SELECT * FROM r15e
UNION ALL SELECT * FROM r16a
UNION ALL SELECT * FROM r16b
UNION ALL SELECT * FROM r16c
UNION ALL SELECT * FROM r16d
UNION ALL SELECT * FROM r16e
UNION ALL SELECT * FROM r17
ORDER BY test_id, test_name;

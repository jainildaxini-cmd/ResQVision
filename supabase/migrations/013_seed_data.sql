-- ============================================================
-- ResQVision: Migration 013 — Development Seed Data
-- ============================================================
-- ██████████████████████████████████████████████████████████
-- ██                   SIMULATED DATA                      ██
-- ██          FOR SIH 2024 DEMO PURPOSES ONLY              ██
-- ██                                                       ██
-- ██  All data in this file is completely fabricated.      ██
-- ██  No real persons, real casualties, or real events     ██
-- ██  are represented here.                                ██
-- ██  Do NOT use for real emergency operations.            ██
-- ██  Do NOT present this as real disaster data.           ██
-- ██                                                       ██
-- ██  Geographic coordinates approximate the               ██
-- ██  Bandra–Kurla Complex (BKC) area, Mumbai.             ██
-- ██  Population figures are invented for demo purposes.   ██
-- ██████████████████████████████████████████████████████████
--
-- To reset seed data: run 013_seed_data_reset.sql (in tests/)
-- To reload: re-run this file after the reset.
-- ============================================================

DO $$
DECLARE
    -- Fixed UUIDs for seed data (deterministic, safe for re-seeding)
    v_event_id      UUID := '11111111-0000-4000-a000-000000000001'::UUID;
    v_area_id       UUID := '22222222-0000-4000-a000-000000000001'::UUID;
    v_model_id      UUID := '33333333-0000-4000-a000-000000000001'::UUID;
    v_sat1_id       UUID := '44444444-0000-4000-a000-000000000001'::UUID;
    v_sat2_id       UUID := '44444444-0000-4000-a000-000000000002'::UUID;
    v_det_id        UUID := '55555555-0000-4000-a000-000000000001'::UUID;

    -- Zone IDs (Z001–Z007)
    v_z1 UUID := 'a1a1a1a1-0000-4000-a000-000000000001'::UUID;
    v_z2 UUID := 'a2a2a2a2-0000-4000-a000-000000000002'::UUID;
    v_z3 UUID := 'a3a3a3a3-0000-4000-a000-000000000003'::UUID;
    v_z4 UUID := 'a4a4a4a4-0000-4000-a000-000000000004'::UUID;
    v_z5 UUID := 'a5a5a5a5-0000-4000-a000-000000000005'::UUID;
    v_z6 UUID := 'a6a6a6a6-0000-4000-a000-000000000006'::UUID;
    v_z7 UUID := 'a7a7a7a7-0000-4000-a000-000000000007'::UUID;

    -- Facility IDs: hospitals
    v_h1 UUID := 'b1b1b1b1-0000-4000-a000-000000000001'::UUID;
    v_h2 UUID := 'b2b2b2b2-0000-4000-a000-000000000002'::UUID;
    v_h3 UUID := 'b3b3b3b3-0000-4000-a000-000000000003'::UUID;
    -- Facility IDs: shelters
    v_s1 UUID := 'b4b4b4b4-0000-4000-a000-000000000004'::UUID;
    v_s2 UUID := 'b5b5b5b5-0000-4000-a000-000000000005'::UUID;
    v_s3 UUID := 'b6b6b6b6-0000-4000-a000-000000000006'::UUID;

    -- Vulnerability score IDs
    v_vs1 UUID := 'c1c1c1c1-0000-4000-a000-000000000001'::UUID;
    v_vs2 UUID := 'c2c2c2c2-0000-4000-a000-000000000002'::UUID;
    v_vs3 UUID := 'c3c3c3c3-0000-4000-a000-000000000003'::UUID;
    v_vs4 UUID := 'c4c4c4c4-0000-4000-a000-000000000004'::UUID;
    v_vs5 UUID := 'c5c5c5c5-0000-4000-a000-000000000005'::UUID;
    v_vs6 UUID := 'c6c6c6c6-0000-4000-a000-000000000006'::UUID;
    v_vs7 UUID := 'c7c7c7c7-0000-4000-a000-000000000007'::UUID;

BEGIN

-- ============================================================
-- GUARD: Skip if seed data already exists
-- ============================================================
IF EXISTS (SELECT 1 FROM events WHERE id = v_event_id) THEN
    RAISE NOTICE '[SEED] Seed data already exists. Skipping. Run reset script first to re-seed.';
    RETURN;
END IF;

RAISE NOTICE '[SEED] Inserting ResQVision SIH demo seed data...';

-- ============================================================
-- 1. EVENT
-- ============================================================
INSERT INTO events (id, name, disaster_type, description, region, status, start_time, created_at, updated_at)
VALUES (
    v_event_id,
    '[SIMULATED] Mumbai Urban Flood 2024 — SIH Demo',
    'urban_flood',
    'Simulated urban flood scenario for Smart India Hackathon 2024 demonstration. '
    'Based on a hypothetical extreme rainfall event in the Bandra–Kurla Complex watershed. '
    'ALL DATA IS FABRICATED. Do not use for real emergency response.',
    'Bandra–Kurla Complex (BKC), Mumbai, Maharashtra',
    'active',
    '2024-07-15 03:00:00+05:30',
    NOW(), NOW()
);

-- ============================================================
-- 2. STUDY AREA
--    Approximate bounding box: BKC watershed area (~14.5 sq km)
--    Coordinates: WGS84, approximate only
-- ============================================================
INSERT INTO study_areas (id, event_id, name, geometry, area_sq_km, created_at, updated_at)
VALUES (
    v_area_id,
    v_event_id,
    '[SIMULATED] BKC Watershed Study Area',
    ST_GeomFromText(
        'POLYGON((
            72.855 19.040,
            72.890 19.040,
            72.890 19.075,
            72.855 19.075,
            72.855 19.040
        ))', 4326),
    14.5,
    NOW(), NOW()
);

-- ============================================================
-- 3. MODEL VERSION
-- ============================================================
INSERT INTO model_versions (id, model_name, model_type, version, framework, description, metrics, created_at)
VALUES (
    v_model_id,
    'ResQVision-FloodVulnerability',
    'vulnerability_scoring',
    'v0.1-sih-demo',
    'python-rules',
    '[SIMULATED] Rule-based vulnerability scoring model for SIH 2024 demo. '
    'Uses illustrative component weights. NOT operationally validated. '
    'Not scientifically proven for deployment without expert review.',
    '{
        "note": "Illustrative weights only. Not scientifically validated.",
        "data_sources_simulated": ["OpenStreetMap approximations", "Census-based estimates"],
        "status": "demo",
        "version_date": "2024-07-01"
    }'::JSONB,
    NOW()
);

-- ============================================================
-- 4. ZONES (7 zones within BKC area)
--    Arranged in a 3×3 grid minus 2, each ~1.6–3.4 sq km
--    Lower-left to upper-right, consistent coordinate system
-- ============================================================
INSERT INTO zones (id, event_id, study_area_id, zone_code, geometry, area_sq_km, created_at, updated_at)
VALUES
    -- Row 1 (South): Z001, Z002, Z003
    (v_z1, v_event_id, v_area_id, 'Z001',
     ST_GeomFromText('POLYGON((72.855 19.040,72.867 19.040,72.867 19.050,72.855 19.050,72.855 19.040))', 4326),
     1.8, NOW(), NOW()),
    (v_z2, v_event_id, v_area_id, 'Z002',
     ST_GeomFromText('POLYGON((72.867 19.040,72.879 19.040,72.879 19.050,72.867 19.050,72.867 19.040))', 4326),
     1.8, NOW(), NOW()),
    (v_z3, v_event_id, v_area_id, 'Z003',
     ST_GeomFromText('POLYGON((72.879 19.040,72.890 19.040,72.890 19.050,72.879 19.050,72.879 19.040))', 4326),
     1.6, NOW(), NOW()),
    -- Row 2 (Middle): Z004, Z005
    (v_z4, v_event_id, v_area_id, 'Z004',
     ST_GeomFromText('POLYGON((72.855 19.050,72.867 19.050,72.867 19.062,72.855 19.062,72.855 19.050))', 4326),
     1.8, NOW(), NOW()),
    (v_z5, v_event_id, v_area_id, 'Z005',
     ST_GeomFromText('POLYGON((72.867 19.050,72.879 19.050,72.879 19.062,72.867 19.062,72.867 19.050))', 4326),
     1.8, NOW(), NOW()),
    -- Row 3 (North): Z006, Z007
    (v_z6, v_event_id, v_area_id, 'Z006',
     ST_GeomFromText('POLYGON((72.855 19.062,72.879 19.062,72.879 19.075,72.855 19.075,72.855 19.062))', 4326),
     3.4, NOW(), NOW()),
    (v_z7, v_event_id, v_area_id, 'Z007',
     ST_GeomFromText('POLYGON((72.879 19.050,72.890 19.050,72.890 19.075,72.879 19.075,72.879 19.050))', 4326),
     3.4, NOW(), NOW());

-- ============================================================
-- 5. ZONE FEATURES
--    Simulated feature vectors with deliberate risk variation.
--    Z004 is the most critical: very high hazard, very low connectivity.
--    Z006 is the safest: low hazard, good access.
-- ============================================================
INSERT INTO zone_features (
    zone_id, hazard_score, population_exposure, vulnerable_population_indicator,
    road_accessibility_score, hospital_access_score, shelter_access_score,
    infrastructure_impact_score, connectivity_score, reporting_score,
    forecasted_hazard_growth, data_completeness_score, calculated_at, created_at, updated_at
) VALUES
    -- Z001: High hazard, dense population, near-zero connectivity [SIMULATED]
    (v_z1, 88, 24000, 72, 25, 30, 20, 80, 20, 15, 78, 90, NOW(), NOW(), NOW()),
    -- Z002: High hazard, dense population, partial connectivity [SIMULATED]
    (v_z2, 75, 18000, 60, 40, 45, 35, 65, 45, 40, 60, 85, NOW(), NOW(), NOW()),
    -- Z003: Moderate hazard, mixed area [SIMULATED]
    (v_z3, 55, 12000, 45, 60, 55, 50, 45, 65, 60, 40, 88, NOW(), NOW(), NOW()),
    -- Z004: CRITICAL — very high hazard, zero connectivity, blocked roads [SIMULATED]
    (v_z4, 92, 31000, 80, 15, 20, 10, 90, 8, 8, 85, 82, NOW(), NOW(), NOW()),
    -- Z005: Moderate, good access [SIMULATED]
    (v_z5, 48, 9500, 35, 72, 68, 65, 38, 78, 75, 30, 92, NOW(), NOW(), NOW()),
    -- Z006: Low hazard, best access [SIMULATED]
    (v_z6, 32, 7000, 28, 80, 75, 72, 25, 85, 82, 20, 95, NOW(), NOW(), NOW()),
    -- Z007: High hazard, high infrastructure damage, low reporting [SIMULATED]
    (v_z7, 70, 15000, 55, 30, 35, 28, 75, 25, 20, 65, 80, NOW(), NOW(), NOW());

-- ============================================================
-- 6. FACILITIES — 3 Hospitals, 3 Shelters
--    Coordinates are approximate BKC-area points
-- ============================================================
INSERT INTO facilities (id, name, facility_type, geometry, address, capacity, status, event_id, metadata, created_at, updated_at)
VALUES
    -- Hospitals
    (v_h1, '[SIMULATED] Bandra General Hospital', 'hospital',
     ST_GeomFromText('POINT(72.8347 19.0550)', 4326),
     'Western Express Highway, Bandra West, Mumbai', 350, 'operational', v_event_id,
     '{"note": "SIMULATED. Fictional facility.", "departments": ["emergency", "ICU", "surgery"]}'::JSONB, NOW(), NOW()),
    (v_h2, '[SIMULATED] Dharavi Community Hospital', 'hospital',
     ST_GeomFromText('POINT(72.8570 19.0460)', 4326),
     'Dharavi Road, Mumbai', 180, 'operational', v_event_id,
     '{"note": "SIMULATED. Fictional facility.", "departments": ["emergency", "general"]}'::JSONB, NOW(), NOW()),
    (v_h3, '[SIMULATED] Kurla District Hospital', 'hospital',
     ST_GeomFromText('POINT(72.8850 19.0650)', 4326),
     'LBS Marg, Kurla West, Mumbai', 220, 'damaged', v_event_id,
     '{"note": "SIMULATED. Fictional facility. Partially damaged in scenario.", "available_capacity": 80}'::JSONB, NOW(), NOW()),
    -- Shelters
    (v_s1, '[SIMULATED] BKC Emergency Shelter Alpha', 'shelter',
     ST_GeomFromText('POINT(72.8680 19.0600)', 4326),
     'BKC Exhibition Grounds, Bandra East, Mumbai', 1200, 'operational', v_event_id,
     '{"note": "SIMULATED.", "current_occupancy": 450}'::JSONB, NOW(), NOW()),
    (v_s2, '[SIMULATED] Dharavi Relief Camp', 'shelter',
     ST_GeomFromText('POINT(72.8560 19.0430)', 4326),
     'Dharavi Sports Complex, Mumbai', 800, 'operational', v_event_id,
     '{"note": "SIMULATED.", "current_occupancy": 280}'::JSONB, NOW(), NOW()),
    (v_s3, '[SIMULATED] Chunabhatti Community Shelter', 'shelter',
     ST_GeomFromText('POINT(72.8790 19.0490)', 4326),
     'Chunabhatti Road, Mumbai', 500, 'operational', v_event_id,
     '{"note": "SIMULATED.", "current_occupancy": 120}'::JSONB, NOW(), NOW());

-- ============================================================
-- 7. ZONE-FACILITY ACCESS
--    Simulated route distances and accessibility scores
-- ============================================================
INSERT INTO zone_facility_access (zone_id, facility_id, distance_km, estimated_travel_time_minutes, accessibility_score, road_status, calculated_at)
VALUES
    -- Z001 (high risk) → hospitals/shelters: partial to blocked
    (v_z1, v_h1, 2.8, 55, 28, 'partially_blocked', NOW()),
    (v_z1, v_h2, 0.9, 22, 52, 'partially_blocked', NOW()),
    (v_z1, v_s2, 1.1, 20, 58, 'partially_blocked', NOW()),
    -- Z002 → nearest facilities
    (v_z2, v_h2, 1.5, 28, 42, 'partially_blocked', NOW()),
    (v_z2, v_s1, 2.2, 40, 38, 'partially_blocked', NOW()),
    (v_z2, v_s2, 0.8, 18, 55, 'partially_blocked', NOW()),
    -- Z003 → relatively better access
    (v_z3, v_h3, 1.4, 18, 65, 'clear', NOW()),
    (v_z3, v_s3, 0.7, 10, 75, 'clear', NOW()),
    -- Z004 (CRITICAL — silent high risk): all routes blocked
    (v_z4, v_h2, 1.2, 40, 12, 'blocked', NOW()),
    (v_z4, v_s2, 0.8, 35, 10, 'blocked', NOW()),
    (v_z4, v_s3, 2.5, 70, 8,  'blocked', NOW()),
    -- Z005 → good access
    (v_z5, v_h3, 1.8, 22, 72, 'clear', NOW()),
    (v_z5, v_s1, 1.0, 14, 82, 'clear', NOW()),
    -- Z006 → best access (lowest risk zone)
    (v_z6, v_h3, 2.5, 28, 84, 'clear', NOW()),
    (v_z6, v_s1, 1.5, 18, 90, 'clear', NOW()),
    -- Z007 → high infrastructure damage, partial access
    (v_z7, v_h3, 1.2, 22, 33, 'partially_blocked', NOW()),
    (v_z7, v_s3, 0.9, 25, 30, 'partially_blocked', NOW());

-- ============================================================
-- 8. SATELLITE IMAGERY (metadata + file references — no actual files)
-- ============================================================
INSERT INTO satellite_imagery (id, event_id, study_area_id, source, satellite, sensor, image_type,
    acquisition_time, file_url, thumbnail_url, cloud_cover, resolution_meters,
    processing_status, metadata, created_at)
VALUES
    (v_sat1_id, v_event_id, v_area_id,
     'Copernicus Emergency Management Service',
     'Sentinel-1A', 'SAR C-band (IW)', 'SAR',
     '2024-07-15 06:28:00+05:30',
     'satellite-data/sim_sentinel1a_20240715_bkc_VV.tif',
     'satellite-data/thumbs/sim_sentinel1a_20240715_bkc_thumb.png',
     NULL, 10.0, 'complete',
     '{"note": "SIMULATED reference. File does not exist. SIH demo only.",
       "orbit_direction": "ascending", "polarization": "VV+VH",
       "pass": "descending", "scene_id": "S1A_IW_SLC_20240715"}'::JSONB,
     NOW()),
    (v_sat2_id, v_event_id, v_area_id,
     'ISRO BHUVAN National Remote Sensing Centre',
     'RESOURCESAT-2A', 'LISS-IV', 'optical',
     '2024-07-15 10:12:00+05:30',
     'satellite-data/sim_resourcesat2a_20240715_bkc_321.tif',
     'satellite-data/thumbs/sim_resourcesat2a_20240715_bkc_thumb.png',
     24.0, 5.8, 'complete',
     '{"note": "SIMULATED reference. File does not exist. SIH demo only.",
       "bands": "Green+Red+NIR", "scene_id": "R2A_LISSIV_20240715_BKC"}'::JSONB,
     NOW());

-- ============================================================
-- 9. AFFECTED AREA DETECTION
--    Two non-contiguous flood-affected polygons (MultiPolygon)
-- ============================================================
INSERT INTO affected_area_detections (id, event_id, satellite_image_id, model_version_id,
    affected_area_geometry, affected_area_sq_km, confidence_score, detection_method,
    processing_time_ms, created_at)
VALUES (
    v_det_id,
    v_event_id,
    v_sat1_id,
    v_model_id,
    ST_GeomFromText('MULTIPOLYGON(
        ((72.855 19.040, 72.875 19.040, 72.875 19.062, 72.855 19.062, 72.855 19.040)),
        ((72.879 19.048, 72.890 19.048, 72.890 19.065, 72.879 19.065, 72.879 19.048))
    )', 4326),
    6.8,
    0.82,
    'SAR_change_detection',
    4250,
    NOW()
);

-- ============================================================
-- 10. CONNECTIVITY STATUS
--     Z004: Near-zero connectivity — treat as high uncertainty, not entrapment
-- ============================================================
INSERT INTO connectivity_status (zone_id, connectivity_score, report_count, expected_report_count,
    communication_available, source, observation_time, confidence_score, metadata, created_at)
VALUES
    (v_z1, 20, 2, 15, false, 'telecom_data', '2024-07-15 08:00:00+05:30', 0.70,
     '{"note": "SIMULATED. Low connectivity = data uncertainty, NOT entrapment evidence."}'::JSONB, NOW()),
    (v_z2, 45, 8, 20, true,  'field_reports', '2024-07-15 08:30:00+05:30', 0.75,
     '{"note": "SIMULATED."}'::JSONB, NOW()),
    (v_z3, 65, 14, 18, true,  'field_reports', '2024-07-15 08:30:00+05:30', 0.82,
     '{"note": "SIMULATED."}'::JSONB, NOW()),
    (v_z4, 8,  1, 20, false, 'telecom_data', '2024-07-15 08:00:00+05:30', 0.65,
     '{"note": "SIMULATED. Near-zero connectivity. Treat as maximum uncertainty — do NOT interpret as confirmed entrapment."}'::JSONB, NOW()),
    (v_z5, 78, 16, 18, true,  'social_media', '2024-07-15 09:00:00+05:30', 0.85,
     '{"note": "SIMULATED."}'::JSONB, NOW()),
    (v_z6, 85, 18, 20, true,  'field_reports', '2024-07-15 09:00:00+05:30', 0.90,
     '{"note": "SIMULATED."}'::JSONB, NOW()),
    (v_z7, 25, 3, 18, false, 'telecom_data', '2024-07-15 08:00:00+05:30', 0.68,
     '{"note": "SIMULATED. Low reporting = limited data."}'::JSONB, NOW());

-- ============================================================
-- 11. VULNERABILITY SCORES
--     Component scores stored separately for transparency
-- ============================================================
INSERT INTO vulnerability_scores (id, zone_id, model_version_id,
    hazard_component, population_component, accessibility_component,
    medical_access_component, infrastructure_component, connectivity_component,
    vulnerability_score, confidence_score, calculation_method, calculated_at, created_at)
VALUES
    (v_vs1, v_z1, v_model_id, 88, 72, 75, 70, 80, 80, 82, 0.78, 'weighted_sum_v0.1_demo', NOW(), NOW()),
    (v_vs2, v_z2, v_model_id, 75, 60, 60, 55, 65, 55, 65, 0.75, 'weighted_sum_v0.1_demo', NOW(), NOW()),
    (v_vs3, v_z3, v_model_id, 55, 45, 40, 45, 45, 35, 44, 0.80, 'weighted_sum_v0.1_demo', NOW(), NOW()),
    (v_vs4, v_z4, v_model_id, 92, 80, 85, 80, 90, 90, 89, 0.72, 'weighted_sum_v0.1_demo', NOW(), NOW()),
    (v_vs5, v_z5, v_model_id, 48, 35, 28, 32, 38, 22, 35, 0.85, 'weighted_sum_v0.1_demo', NOW(), NOW()),
    (v_vs6, v_z6, v_model_id, 32, 28, 20, 25, 25, 15, 26, 0.88, 'weighted_sum_v0.1_demo', NOW(), NOW()),
    (v_vs7, v_z7, v_model_id, 70, 55, 70, 65, 75, 75, 70, 0.76, 'weighted_sum_v0.1_demo', NOW(), NOW());

-- ============================================================
-- 12. RESCUE PRIORITIES
--     Z004 = rank 1 (critical + silent_high_risk)
--     Z001 = rank 2 (critical + silent_high_risk)
-- ============================================================
INSERT INTO rescue_priorities (event_id, zone_id, vulnerability_score_id,
    priority_rank, priority_level, priority_score, silent_high_risk,
    recommended_action, confidence_score, generated_at, created_at)
VALUES
    (v_event_id, v_z4, v_vs4, 1, 'critical', 89, true,
     '[SIMULATED] Recommend aerial reconnaissance of Z004. Very high modeled vulnerability, near-zero communication signal, all road routes blocked. '
     'High-uncertainty zone — requires independent ground or aerial verification before rescue deployment.',
     0.72, NOW(), NOW()),
    (v_event_id, v_z1, v_vs1, 2, 'critical', 82, true,
     '[SIMULATED] Recommend ground reconnaissance of Z001 via alternative access. '
     'High hazard score and high population exposure with limited communication data. '
     'Verify conditions independently before committing rescue resources.',
     0.78, NOW(), NOW()),
    (v_event_id, v_z7, v_vs7, 3, 'high', 70, false,
     '[SIMULATED] Recommend field assessment of Z007. High infrastructure impact score. '
     'Moderate population exposure. Partial road access available.',
     0.76, NOW(), NOW()),
    (v_event_id, v_z2, v_vs2, 4, 'high', 65, false,
     '[SIMULATED] Deploy field assessment team to Z002. Partial road access available via eastern approach.',
     0.75, NOW(), NOW()),
    (v_event_id, v_z3, v_vs3, 5, 'medium', 44, false,
     '[SIMULATED] Monitor Z003. Moderate hazard. Some connectivity available. '
     'Assess after critical zones are addressed.',
     0.80, NOW(), NOW()),
    (v_event_id, v_z5, v_vs5, 6, 'low', 35, false,
     '[SIMULATED] Z005: Low priority. Good road accessibility and facility access. Continue monitoring.',
     0.85, NOW(), NOW()),
    (v_event_id, v_z6, v_vs6, 7, 'low', 26, false,
     '[SIMULATED] Z006: Lowest modeled vulnerability. Good access to hospitals and shelters. Routine monitoring.',
     0.88, NOW(), NOW());

-- ============================================================
-- 13. EVIDENCE RECORDS
-- ============================================================
INSERT INTO evidence (event_id, zone_id, evidence_type, source, description, confidence_score, observed_at, created_at)
VALUES
    (v_event_id, v_z1, 'satellite',
     'Sentinel-1A SAR (SIMULATED)',
     '[SIMULATED] SAR backscatter change detection indicates water inundation extent in Z001 sector.',
     0.82, '2024-07-15 06:28:00+05:30', NOW()),
    (v_event_id, v_z4, 'satellite',
     'Sentinel-1A SAR (SIMULATED)',
     '[SIMULATED] SAR analysis indicates maximum flood extent in Z004. Road network appears submerged in imagery.',
     0.82, '2024-07-15 06:28:00+05:30', NOW()),
    (v_event_id, v_z4, 'connectivity',
     'Telecom network monitoring (SIMULATED)',
     '[SIMULATED] Mobile network cell tower offline in Z004 sector. '
     'Communication absence represents data uncertainty — NOT confirmation of trapped persons.',
     0.65, '2024-07-15 08:00:00+05:30', NOW()),
    (v_event_id, v_z2, 'road',
     'Field responder report (SIMULATED)',
     '[SIMULATED] Field team reports western arterial road partially blocked by debris. Eastern approach passable.',
     0.75, '2024-07-15 09:00:00+05:30', NOW()),
    (v_event_id, v_z3, 'report',
     'NGO ground team (SIMULATED)',
     '[SIMULATED] Ground team from Dharavi NGO reports moderate flooding, knee-deep in low-lying streets. '
     'Community hall on elevated ground accessible.',
     0.78, '2024-07-15 09:30:00+05:30', NOW());

-- ============================================================
-- 14. ZONE REPORTS
-- ============================================================
INSERT INTO zone_reports (zone_id, source_type, description, report_status,
    reported_at, verified, verification_notes, created_at)
VALUES
    (v_z1, 'field_responder',
     '[SIMULATED] Water level approximately 1.2m in residential side streets. Residents reported on upper floors. No personal details collected.',
     'verified', '2024-07-15 07:00:00+05:30', true, 'Confirmed by field coordinator at 07:45 IST', NOW()),
    (v_z4, 'automated',
     '[SIMULATED] IoT water-level gauge reports rapid rise, current reading: 2.1m above street level. Sensor confidence: 71%.',
     'pending', '2024-07-15 07:30:00+05:30', false, NULL, NOW()),
    (v_z2, 'field_responder',
     '[SIMULATED] Ground team reports moderate flooding, approx 0.6m in streets. Eastern arterial road passable.',
     'verified', '2024-07-15 09:00:00+05:30', true, 'Verified by incident commander', NOW());

-- ============================================================
-- 15. GENERATED REPORT (file reference only)
-- ============================================================
INSERT INTO generated_reports (event_id, report_type, title, summary, file_url, generated_by, created_at)
VALUES (
    v_event_id,
    'situation_report',
    '[SIMULATED] Situation Report #1 — BKC Flood 2024 (SIH Demo)',
    'Initial AI-assisted situation assessment. 7 zones analyzed. 2 critical zones flagged (Z004, Z001). '
    '2 silent high-risk zones identified with limited communication data. '
    'All data is simulated for SIH 2024 demo purposes only.',
    'generated-reports/sim_sitrep_001_bkc_flood_2024.pdf',
    'system',
    NOW()
);

-- ============================================================
-- 16. AUDIT LOG (sample entry for seed event)
-- ============================================================
INSERT INTO audit_logs (event_id, action, actor_type, old_data, new_data, created_at)
VALUES (
    v_event_id,
    'priorities_generated',
    'system',
    NULL,
    '{
        "zones_scored": 7,
        "critical_zones": 2,
        "silent_high_risk_zones": 2,
        "model_version": "v0.1-sih-demo",
        "note": "SIMULATED — SIH demo seed data"
    }'::JSONB,
    NOW()
);

-- ============================================================
-- 17. HUMAN OVERRIDE (sample — demonstrates the override workflow)
--     Z003 was medium but field coordinator upgraded to high
--     after observing elderly residents not captured by the model.
-- ============================================================
INSERT INTO human_overrides (event_id, zone_id, original_priority, new_priority, reason, operator_id, created_at)
VALUES (
    v_event_id,
    v_z3,
    'medium',
    'high',
    '[SIMULATED OVERRIDE] Field coordinator upgraded Z003 from medium to high priority '
    'based on direct ground observation of a large elderly care facility not represented in the AI model data. '
    'Model data completeness for this zone was 88% — missing facility data caused under-weighting. '
    'Override submitted by authorized incident coordinator.',
    '00000000-0000-4000-a000-000000000099'::UUID,
    NOW()
);

-- ============================================================
-- 18. PREDICTIONS (optional future-risk feature demo)
-- ============================================================
INSERT INTO predictions (zone_id, model_version_id, current_risk_score,
    predicted_risk_score, prediction_horizon_hours, confidence_score,
    prediction_status, predicted_at, created_at)
VALUES
    (v_z1, v_model_id, 82, 88, 6, 0.62, 'complete', NOW(), NOW()),
    (v_z4, v_model_id, 89, 93, 6, 0.58, 'complete', NOW(), NOW()),
    (v_z6, v_model_id, 26, 22, 6, 0.72, 'complete', NOW(), NOW());

RAISE NOTICE '[SEED] ResQVision SIH demo seed data inserted successfully.';
RAISE NOTICE '[SEED] Event ID: %', v_event_id;
RAISE NOTICE '[SEED] Study Area ID: %', v_area_id;
RAISE NOTICE '[SEED] Zones: Z001 through Z007';
RAISE NOTICE '[SEED] Critical zones: Z004 (rank 1), Z001 (rank 2)';
RAISE NOTICE '[SEED] Silent high-risk zones: Z004, Z001';
RAISE NOTICE '[SEED] All data is SIMULATED for SIH demo purposes only.';

END $$;

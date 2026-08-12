-- ============================================================
-- ResQVision: Migration 005 — Satellite Imagery, Model Versions,
--             and Affected Area Detections
-- ============================================================
-- Creates:
--   - satellite_imagery: Metadata + object-storage references (NO large files stored here)
--   - model_versions: Registry of AI models used to generate results
--   - affected_area_detections: AI-detected flood-affected polygons
--
-- IMPORTANT: Large satellite raster files are stored in Supabase Storage
-- (bucket: satellite-data). This table stores metadata and file URLs only.
-- ============================================================

-- ============================================================
-- TABLE: satellite_imagery
-- One row per satellite image acquired during an event.
-- file_url and thumbnail_url reference Supabase Storage objects.
-- ============================================================
CREATE TABLE IF NOT EXISTS satellite_imagery (
    id                  UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id            UUID
                        REFERENCES events(id) ON DELETE SET NULL,
    study_area_id       UUID
                        REFERENCES study_areas(id) ON DELETE SET NULL,
    source              TEXT,       -- e.g. 'Copernicus EMSR', 'ISRO BHUVAN', 'NASA Earthdata'
    satellite           TEXT,       -- e.g. 'Sentinel-1', 'RESOURCESAT-2A', 'Landsat-8'
    sensor              TEXT,       -- e.g. 'SAR C-band', 'LISS-IV', 'OLI'
    image_type          TEXT,       -- e.g. 'optical', 'SAR', 'thermal', 'multispectral'
    acquisition_time    TIMESTAMPTZ,
    file_url            TEXT,       -- Reference to Supabase Storage object (NOT a file blob)
    thumbnail_url       TEXT,       -- Smaller preview image for dashboard display
    cloud_cover         NUMERIC     CHECK (cloud_cover BETWEEN 0 AND 100),
    resolution_meters   NUMERIC     CHECK (resolution_meters > 0),
    processing_status   TEXT        NOT NULL DEFAULT 'pending'
                        CHECK (processing_status IN ('pending', 'processing', 'complete', 'failed')),
    metadata            JSONB,      -- Flexible: orbit, polarization, bands, etc.
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE satellite_imagery IS
    'Metadata and object-storage references for satellite imagery. NEVER store large raster files as database blobs. Use Supabase Storage bucket "satellite-data".';
COMMENT ON COLUMN satellite_imagery.file_url IS
    'Reference to Supabase Storage or external CDN URL. The file itself is NOT stored in PostgreSQL.';
COMMENT ON COLUMN satellite_imagery.cloud_cover IS
    'Percentage of image obscured by cloud. 0=clear, 100=fully obscured.';

-- ============================================================
-- TABLE: model_versions
-- Registry of AI/ML models used to generate results in ResQVision.
-- Every AI-generated result (detection, score, priority, prediction)
-- MUST reference the model version that produced it.
-- This enables full result traceability and model comparison.
-- ============================================================
CREATE TABLE IF NOT EXISTS model_versions (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    model_name      TEXT        NOT NULL,
    model_type      TEXT,       -- e.g. 'flood_detection', 'vulnerability_scoring', 'priority_ranking'
    version         TEXT        NOT NULL,
    framework       TEXT,       -- e.g. 'pytorch', 'tensorflow', 'sklearn', 'python-rules'
    description     TEXT,
    metrics         JSONB,      -- Flexible: {"accuracy": 0.91, "f1": 0.88, "note": "..."}
    artifact_url    TEXT,       -- Reference to model artifact in Supabase Storage bucket "model-artifacts"
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- A model name + version combination must be unique
    CONSTRAINT model_versions_unique_name_version
        UNIQUE (model_name, version)
);

COMMENT ON TABLE model_versions IS
    'Registry of AI model versions. All AI-generated results must reference the model that produced them. Required for result traceability.';
COMMENT ON COLUMN model_versions.metrics IS
    'Model performance metrics. Values are informational — not operational validation claims.';
COMMENT ON COLUMN model_versions.artifact_url IS
    'Reference to model artifact in Supabase Storage bucket "model-artifacts". Not a database blob.';

-- ============================================================
-- TABLE: affected_area_detections
-- AI-detected flood-affected polygons from satellite imagery.
-- These are AI OUTPUTS — require human verification before operational use.
-- confidence_score is model confidence, NOT ground truth certainty.
-- ============================================================
CREATE TABLE IF NOT EXISTS affected_area_detections (
    id                      UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id                UUID
                            REFERENCES events(id) ON DELETE SET NULL,
    satellite_image_id      UUID
                            REFERENCES satellite_imagery(id) ON DELETE SET NULL,
    model_version_id        UUID
                            REFERENCES model_versions(id) ON DELETE SET NULL,
    affected_area_geometry  GEOMETRY(MULTIPOLYGON, 4326),
    affected_area_sq_km     NUMERIC     CHECK (affected_area_sq_km >= 0),
    -- confidence_score: 0.0 (no confidence) to 1.0 (maximum model confidence)
    confidence_score        NUMERIC     CHECK (confidence_score BETWEEN 0 AND 1),
    detection_method        TEXT,       -- e.g. 'SAR_change_detection', 'optical_classification'
    processing_time_ms      INTEGER     CHECK (processing_time_ms >= 0),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE affected_area_detections IS
    'AI-detected affected area geometries from satellite imagery. AI-generated — require human verification. confidence_score is model confidence, not ground truth.';
COMMENT ON COLUMN affected_area_detections.confidence_score IS
    '0.0 to 1.0. Represents model confidence only. Does NOT imply operational certainty. Human verification required.';
COMMENT ON COLUMN affected_area_detections.affected_area_geometry IS
    'MULTIPOLYGON in WGS84. May contain multiple non-contiguous flooded areas. GIST indexed in migration 009.';

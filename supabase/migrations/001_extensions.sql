-- ============================================================
-- ResQVision: Migration 001 — PostgreSQL Extensions
-- ============================================================
-- Run this FIRST. All subsequent migrations depend on these extensions.
--
-- HOW TO ENABLE POSTGIS IN SUPABASE:
--   Dashboard → Database → Extensions → Enable "postgis"
--   OR: this migration will attempt to enable it via SQL.
--   Supabase hosted projects support PostGIS natively.
--
-- IMPORTANT: Do NOT run this against a production database that
-- already has these extensions enabled — the IF NOT EXISTS guard
-- makes this safe to re-run.
-- ============================================================

-- UUID generation (gen_random_uuid() is built-in since PG14,
-- but uuid-ossp provides uuid_generate_v4() as a fallback)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- PostGIS: Adds geometry types, spatial functions, GIST indexes
-- Required for all geographic columns in ResQVision
CREATE EXTENSION IF NOT EXISTS "postgis";

-- pgcrypto: Provides cryptographic functions
-- Available for future use (token signing, etc.)
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

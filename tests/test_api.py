# -*- coding: utf-8 -*-
"""
ResQVision -- API Endpoint Integration Test
===========================================
Tests all 7 read-only endpoints against the seeded Mumbai BKC demo data.
Uses deterministic UUIDs from 013_seed_data.sql.
"""
import httpx
import json
import sys

BASE = "http://127.0.0.1:8000/api/v1"

# Deterministic seed UUIDs from 013_seed_data.sql
SEED_EVENT_ID = "11111111-0000-4000-a000-000000000001"
ZONE_Z1_ID    = "a1a1a1a1-0000-4000-a000-000000000001"
ZONE_Z4_ID    = "a4a4a4a4-0000-4000-a000-000000000004"
FAKE_ID       = "ffffffff-ffff-4fff-afff-ffffffffffff"

results = []

def test(name, method, url, expect_status):
    try:
        if method == "POST":
            r = httpx.post(url, timeout=15)
        else:
            r = httpx.get(url, timeout=15)
        passed = r.status_code == expect_status
        status = "PASS" if passed else "FAIL"
        body = r.json() if r.status_code < 500 else r.text[:200]
        results.append({
            "test": name,
            "status": status,
            "http": r.status_code,
            "expected": expect_status,
        })
        tag = "[PASS]" if passed else "[FAIL]"
        print(f"{tag} {name}")
        print(f"   HTTP {r.status_code} (expected {expect_status})")
        if isinstance(body, dict):
            # Print a summary, not the full body
            keys = list(body.keys())
            print(f"   Response keys: {keys}")
            if "count" in body:
                print(f"   count: {body['count']}")
        elif isinstance(body, list):
            print(f"   Returned {len(body)} items")
            if body:
                print(f"   First item keys: {list(body[0].keys())}")
        print()
        sys.stdout.flush()
        return body
    except Exception as e:
        results.append({"test": name, "status": "ERROR", "detail": str(e)})
        print(f"[ERROR] {name}: {e}\n")
        sys.stdout.flush()
        return None



print("=" * 60)
print("  ResQVision API -- Endpoint Integration Tests")
print("=" * 60)
print()

# ---- TEST 1: GET /events ----
body = test("GET /events", "GET", f"{BASE}/events", 200)

# ---- TEST 2: GET /events/{event_id} ----
body = test("GET /events/{event_id}", "GET", f"{BASE}/events/{SEED_EVENT_ID}", 200)
if isinstance(body, dict):
    print(f"   Event name: {body.get('name')}")
    print(f"   Disaster type: {body.get('disaster_type')}")
    print(f"   Status: {body.get('status')}")
    print()

# ---- TEST 3: GET /events/{event_id} -- 404 ----
test("GET /events/{fake_id} (expect 404)", "GET", f"{BASE}/events/{FAKE_ID}", 404)

# ---- TEST 4: GET /events/{event_id}/zones ----
body = test("GET /events/{event_id}/zones", "GET", f"{BASE}/events/{SEED_EVENT_ID}/zones", 200)
if isinstance(body, list):
    for z in body:
        print(f"   Zone: {z['zone_code']} (id: {z['id'][:8]}...)")
    print()

# ---- TEST 5: GET /events/{event_id}/priorities ----
body = test("GET /events/{event_id}/priorities", "GET", f"{BASE}/events/{SEED_EVENT_ID}/priorities", 200)
if isinstance(body, list):
    for p in body:
        print(f"   Rank {p.get('priority_rank')}: {p['priority_level']} - {p.get('recommended_action', 'N/A')[:50]}")
    print()

# ---- TEST 6: GET /zones/{zone_id} -- risk overview ----
body = test("GET /zones/{zone_id} (Z1 overview)", "GET", f"{BASE}/zones/{ZONE_Z1_ID}", 200)
if isinstance(body, dict):
    print(f"   Zone: {body.get('zone_code')}")
    print(f"   Hazard: {body.get('hazard_score')}")
    print(f"   Population: {body.get('population_exposure')}")
    print(f"   Vulnerability: {body.get('vulnerability_score')}")
    print(f"   Priority: {body.get('priority_level')} (rank {body.get('priority_rank')})")
    print(f"   Silent high risk: {body.get('silent_high_risk')}")
    print()

# ---- TEST 7: GET /zones/{zone_id} -- 404 ----
test("GET /zones/{fake_id} (expect 404)", "GET", f"{BASE}/zones/{FAKE_ID}", 404)

# ---- TEST 8: GET /zones/{zone_id}/evidence ----
body = test("GET /zones/{zone_id}/evidence (Z1)", "GET", f"{BASE}/zones/{ZONE_Z1_ID}/evidence", 200)
if isinstance(body, list):
    for e in body:
        print(f"   Evidence: {e['evidence_type']} - {e.get('description', 'N/A')[:60]}")
    print()

# ---- TEST 9: GET /zones/{zone_id}/facilities ----
body = test("GET /zones/{zone_id}/facilities (Z1)", "GET", f"{BASE}/zones/{ZONE_Z1_ID}/facilities", 200)
if isinstance(body, list):
    for f in body:
        print(f"   Facility: {f['name']} ({f['facility_type']}) - {f.get('distance_km')} km")
    print()

# ---- TEST 10: GET /zones/{zone_id}/evidence -- 404 ----
test("GET /zones/{fake_id}/evidence (expect 404)", "GET", f"{BASE}/zones/{FAKE_ID}/evidence", 404)

# ---- TEST 11: GET /zones/{zone_id}/facilities -- 404 ----
test("GET /zones/{fake_id}/facilities (expect 404)", "GET", f"{BASE}/zones/{FAKE_ID}/facilities", 404)

# ---- TEST 12: GET /events/{event_id}/silent-zones ----
body = test("GET /events/{event_id}/silent-zones", "GET", f"{BASE}/events/{SEED_EVENT_ID}/silent-zones", 200)
if isinstance(body, list):
    print(f"   Silent zones found: {len(body)}")
    for sz in body:
        print(f"   Silent Zone: {sz.get('zone_code')} - Risk: {sz.get('vulnerability_score')} - Rank: {sz.get('priority_rank')}")
    print()

# ---- TEST 13: POST /analyze/{event_id} (AI Pipeline) ----
body = test("POST /analyze/{event_id} (AI Risk Scoring)", "POST", f"{BASE}/analyze/{SEED_EVENT_ID}", 200)
if isinstance(body, dict):
    print(f"   Model Version: {body.get('model_version')}")
    print(f"   Zones Analyzed: {body.get('zones_analyzed')}")
    results_list = body.get("results", [])
    if results_list:
        top_zone = results_list[0]
        print(f"   Top Rank Zone: {top_zone.get('zone_id')} ({top_zone.get('ai_risk_score')}) - Level: {top_zone.get('ai_risk_level')}")
        print(f"   Reasons: {top_zone.get('ai_reasons')}")
    print()

# ---- TEST 14: GET /events/{fake_id}/silent-zones -- 404 ----
test("GET /events/{fake_id}/silent-zones (expect 404)", "GET", f"{BASE}/events/{FAKE_ID}/silent-zones", 404)

# ---- TEST 15: POST /analyze/{fake_id} -- 404 ----
test("POST /analyze/{fake_id} (expect 404)", "POST", f"{BASE}/analyze/{FAKE_ID}", 404)


# ---- SUMMARY ----
print("=" * 60)
print("  SUMMARY")
print("=" * 60)
passed = sum(1 for r in results if r["status"] == "PASS")
failed = sum(1 for r in results if r["status"] == "FAIL")
errors = sum(1 for r in results if r["status"] == "ERROR")
print(f"  Total: {len(results)}  |  Passed: {passed}  |  Failed: {failed}  |  Errors: {errors}")
print()

if failed > 0 or errors > 0:
    print("FAILED TESTS:")
    for r in results:
        if r["status"] != "PASS":
            print(f"  - {r['test']}: {r['status']}")
    sys.exit(1)
else:
    print("  All tests passed!")
    sys.exit(0)

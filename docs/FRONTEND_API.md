# ResQVision — Frontend API Integration Guide

This document describes how the frontend team can connect to the ResQVision FastAPI backend.

---

## 1. Overview & Architecture

- **Backend Base URL (Local):** `http://localhost:8000/api/v1` (or custom IP / deployed URL via `NEXT_PUBLIC_API_URL` or `VITE_API_URL`)
- **Interactive OpenAPI Documentation:** `http://localhost:8000/docs`
- **Architecture Principle:** Frontend communicates **exclusively** with the FastAPI backend. The frontend does **NOT** connect directly to Supabase and does **NOT** require any database credentials or the service-role key.
- **Decision-Support Notice:** All AI outputs, risk scores, priority rankings, and recommended actions are **decision-support tools** for human responders, not autonomous commands.

---

## 2. CORS Configuration

The backend is configured to accept requests from frontend applications running on:
- `http://localhost:3000` (Default Next.js / React)
- `http://localhost:5173` (Default Vite)
- Any origin specified in the `.env` variable `FRONTEND_ORIGINS`.

---

## 3. API Endpoints

### 3.1 Event Endpoints

#### `GET /api/v1/events`
Returns a list of all disaster events.
- **Response:**
  ```json
  {
    "events": [
      {
        "id": "11111111-0000-4000-a000-000000000001",
        "name": "[SIMULATED] Mumbai Urban Flood 2024 — SIH Demo",
        "disaster_type": "urban_flood",
        "description": "Simulated monsoon flash flood event in Mumbai BKC and Dharavi area.",
        "region": "Mumbai, Maharashtra, India",
        "status": "active",
        "start_time": "2024-07-26T06:00:00Z",
        "end_time": null,
        "created_at": "2024-07-26T06:00:00Z",
        "updated_at": "2024-07-26T06:00:00Z"
      }
    ],
    "count": 1
  }
  ```

#### `GET /api/v1/events/{event_id}`
Returns full details for a specific event.

#### `GET /api/v1/events/{event_id}/zones`
Returns all geographic zones belonging to the event with their GeoJSON geometry and area.

#### `GET /api/v1/events/{event_id}/priorities`
Returns zones ranked in order of rescue priority ($1 \dots N$).
- **Key Fields:** `priority_rank`, `priority_level` (`critical`, `high`, `medium`, `low`), `priority_score`, `silent_high_risk`, `recommended_action`.

#### `GET /api/v1/events/{event_id}/silent-zones`
Returns zones flagged as **Silent High-Risk** (high hazard/vulnerability combined with communication/reporting blackout).

---

### 3.2 AI Analysis & Scoring Endpoint

#### `POST /api/v1/analyze/{event_id}`
Executes the rule-based AI risk intelligence pipeline across all zones for an event.
- **Model Framework:** `python-rules` (`ResQVision-FloodVulnerability-v0.1-sih-demo`)
- **Formula:** $\text{ai\_risk\_score} = \text{round}(0.70 \times \text{hazard\_risk} + 0.30 \times \text{population\_risk}, 1)$
- **Response Structure:**
  ```json
  {
    "event_id": "11111111-0000-4000-a000-000000000001",
    "model_version": "ResQVision-FloodVulnerability-v0.1-sih-demo",
    "framework": "python-rules",
    "zones_analyzed": 7,
    "results": [
      {
        "zone_id": "Z004",
        "zone_uuid": "a4a4a4a4-0000-4000-a000-000000000004",
        "priority_rank": 1,
        "hazard_score": 92.0,
        "population_exposure": 31000,
        "population_risk": 100.0,
        "hazard_risk": 92.0,
        "ai_risk_score": 94.4,
        "ai_risk_level": "CRITICAL",
        "ai_silent_high_risk": true,
        "ai_reasons": "Very high hazard severity; Very high population exposure; Communication risk with critical vulnerability",
        "ai_reasons_list": [
          "Very high hazard severity",
          "Very high population exposure",
          "Communication risk with critical vulnerability"
        ],
        "existing_vulnerability_score": 89.0
      }
    ],
    "generated_at": "2026-08-15T20:53:21Z"
  }
  ```

---

### 3.3 Zone Detail Endpoints

#### `GET /api/v1/zones/{zone_id}`
Returns complete risk overview combining hazard, exposure, accessibility, multi-criteria vulnerability score, priority rank, and silent high-risk indicators.

#### `GET /api/v1/zones/{zone_id}/evidence`
Returns all supporting evidence records (satellite change detection, field reports, infrastructure alerts).

#### `GET /api/v1/zones/{zone_id}/facilities`
Returns emergency facilities (hospitals, shelters) accessible from the zone, sorted by road distance (`distance_km`) with access status.

---

## 4. Frontend Client Examples

See [`frontend-api-example/apiClient.js`](file:///C:/Users/Jainil%20Daxini/.gemini/antigravity/scratch/resqvision/frontend-api-example/apiClient.js) and [`frontend-api-example/useResQVision.js`](file:///C:/Users/Jainil%20Daxini/.gemini/antigravity/scratch/resqvision/frontend-api-example/useResQVision.js) for ready-to-use JavaScript/React integration code.

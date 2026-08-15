# ResQVision — Backend Data Dictionary & Handoff Reference

## 1. Database Tables (18 Tables)

1. **`events`**: Disaster event records (`id`, `name`, `disaster_type`, `region`, `status`, `start_time`, `end_time`).
2. **`study_areas`**: Bounding polygon and geographic extent for an event.
3. **`zones`**: Primary geographic subdivision with PostGIS polygon geometry (`area_sq_km`, `zone_code`).
4. **`zone_features`**: Multi-dimensional risk features (`hazard_score`, `population_exposure`, `road_accessibility_score`, `connectivity_score`, `reporting_score`).
5. **`facilities`**: Emergency facilities (hospitals, shelters, relief centers).
6. **`zone_facility_access`**: Distance (`distance_km`), travel time, and road connectivity from zones to facilities.
7. **`satellite_imagery`**: Satellite scene metadata (Copernicus Sentinel-1 SAR, ISRO BHUVAN LISS-IV). *Contains metadata and path references only; no physical raster binaries.*
8. **`model_versions`**: AI/ML model registry (`ResQVision-FloodVulnerability`, `v0.1-sih-demo`, framework `python-rules`).
9. **`affected_area_detections`**: AI-detected flood polygons from satellite metadata.
10. **`vulnerability_scores`**: Component breakdown and composite multi-criteria vulnerability score (0–100).
11. **`rescue_priorities`**: Decision-support priority ranking ($1 \dots N$), `priority_score`, `silent_high_risk`, and `recommended_action`.
12. **`connectivity_status`**: Telecommunications and ground reporting metrics. *Low connectivity = data uncertainty, NOT proof of trapped persons.*
13. **`evidence`**: Supporting geospatial and observational evidence items.
14. **`zone_reports`**: Field responder and citizen observations.
15. **`human_overrides`**: Human responder overrides of AI recommendations (audit trail).
16. **`audit_logs`**: System audit trail.
17. **`predictions`**: Future risk forecast records (extensible interface).
18. **`generated_reports`**: PDF and export summaries.

---

## 2. Seed Data (Mumbai BKC Scenario)

- **Event:** `[SIMULATED] Mumbai Urban Flood 2024 — SIH Demo` (`11111111-0000-4000-a000-000000000001`)
- **7 Zones:**
  - `Z004` (Rank 1 Critical, Risk 94.4, Silent High Risk: True)
  - `Z001` (Rank 2 Critical, Risk 84.8, Silent High Risk: True)
  - `Z002` (Rank 3 High, Risk 69.9, Silent High Risk: False)
  - `Z007` (Rank 4 High, Risk 63.5, Silent High Risk: False)
  - `Z003` (Rank 5 Moderate, Risk 50.1, Silent High Risk: False)
  - `Z005` (Rank 6 Moderate, Risk 42.8, Silent High Risk: False)
  - `Z006` (Rank 7 Low, Risk 29.2, Silent High Risk: False)

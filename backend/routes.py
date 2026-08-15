"""
ResQVision — FastAPI API Routes (Read-Only Endpoints)
=====================================================
All endpoints are read-only (GET).
Backend connects to Supabase PostgreSQL via service_role (SQLAlchemy async).
No credentials are exposed to the frontend.

Endpoints:
    GET /events                         — List all events
    GET /events/{event_id}              — Event details
    GET /events/{event_id}/zones        — Zones for an event
    GET /events/{event_id}/priorities   — Rescue priorities (ordered by rank)
    GET /zones/{zone_id}                — Full zone risk overview
    GET /zones/{zone_id}/evidence       — Zone evidence records
    GET /zones/{zone_id}/facilities     — Zone facility access
"""

import uuid

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select, text
from sqlalchemy.ext.asyncio import AsyncSession

from datetime import datetime, timezone

from backend.db.session import get_db
from backend.db.models import (
    Event,
    Zone,
    ZoneFeatures,
    Facility,
    ZoneFacilityAccess,
    RescuePriority,
    VulnerabilityScore,
    Evidence,
)
from backend.db.schemas import (
    EventResponse,
    EventListResponse,
    ZoneResponse,
    RescuePriorityResponse,
    ZoneRiskOverviewResponse,
    EvidenceResponse,
    ZoneFacilityAccessResponse,
    FacilityResponse,
    SilentHighRiskZoneResponse,
    ZoneAIAnalysisResult,
    EventAIAnalysisResponse,
)
from backend.services.ai.scoring import run_event_ai_analysis


router = APIRouter()


# ============================================================
# HELPER: Convert Decimal fields to float for JSON serialization
# ============================================================
def _row_to_dict(row) -> dict:
    """Convert a SQLAlchemy Row (from text queries) to a plain dict with float conversion."""
    d = dict(row._mapping)
    for k, v in d.items():
        # Convert Decimal to float for JSON serialization
        if hasattr(v, "as_integer_ratio"):
            d[k] = float(v)
    return d


# ============================================================
# GET /events — List all events
# ============================================================
@router.get(
    "/events",
    response_model=EventListResponse,
    summary="List all disaster events",
    tags=["Events"],
)
async def list_events(db: AsyncSession = Depends(get_db)):
    result = await db.execute(
        select(Event).order_by(Event.created_at.desc())
    )
    events = result.scalars().all()
    return EventListResponse(
        events=[EventResponse.model_validate(e) for e in events],
        count=len(events),
    )


# ============================================================
# GET /events/{event_id} — Single event details
# ============================================================
@router.get(
    "/events/{event_id}",
    response_model=EventResponse,
    summary="Get event details by ID",
    tags=["Events"],
)
async def get_event(event_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    result = await db.execute(select(Event).where(Event.id == event_id))
    event = result.scalar_one_or_none()
    if not event:
        raise HTTPException(status_code=404, detail=f"Event {event_id} not found")
    return EventResponse.model_validate(event)


# ============================================================
# GET /events/{event_id}/zones — All zones for an event
# ============================================================
@router.get(
    "/events/{event_id}/zones",
    response_model=list[ZoneResponse],
    summary="List zones for an event",
    tags=["Zones"],
)
async def list_event_zones(event_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    # Verify event exists
    event_result = await db.execute(select(Event.id).where(Event.id == event_id))
    if not event_result.scalar_one_or_none():
        raise HTTPException(status_code=404, detail=f"Event {event_id} not found")

    result = await db.execute(
        select(Zone).where(Zone.event_id == event_id).order_by(Zone.zone_code)
    )
    zones = result.scalars().all()
    return [ZoneResponse.model_validate(z) for z in zones]


# ============================================================
# GET /events/{event_id}/priorities — Rescue priorities for event
# Uses the SQL function get_top_rescue_priorities() for consistency
# ============================================================
@router.get(
    "/events/{event_id}/priorities",
    response_model=list[RescuePriorityResponse],
    summary="Rescue priorities for an event (ordered by rank)",
    tags=["Priorities"],
)
async def list_event_priorities(event_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    # Verify event exists
    event_result = await db.execute(select(Event.id).where(Event.id == event_id))
    if not event_result.scalar_one_or_none():
        raise HTTPException(status_code=404, detail=f"Event {event_id} not found")

    result = await db.execute(
        select(RescuePriority)
        .where(RescuePriority.event_id == event_id)
        .order_by(RescuePriority.priority_rank.asc().nullslast())
    )
    priorities = result.scalars().all()
    return [RescuePriorityResponse.model_validate(p) for p in priorities]


# ============================================================
# GET /zones/{zone_id} — Full zone risk overview
# Uses the SQL function get_zone_risk_overview() for the composite view
# ============================================================
@router.get(
    "/zones/{zone_id}",
    response_model=ZoneRiskOverviewResponse,
    summary="Full zone risk overview (features + vulnerability + priority)",
    tags=["Zones"],
)
async def get_zone_overview(zone_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    result = await db.execute(
        text("SELECT * FROM get_zone_risk_overview(:zone_id)"),
        {"zone_id": zone_id},
    )
    row = result.fetchone()
    if not row:
        raise HTTPException(status_code=404, detail=f"Zone {zone_id} not found")
    return ZoneRiskOverviewResponse(**_row_to_dict(row))


# ============================================================
# GET /zones/{zone_id}/evidence — Evidence records for a zone
# Uses the SQL function get_zone_evidence() for consistency
# ============================================================
@router.get(
    "/zones/{zone_id}/evidence",
    response_model=list[EvidenceResponse],
    summary="Evidence records for a zone",
    tags=["Evidence"],
)
async def list_zone_evidence(zone_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    # Verify zone exists
    zone_result = await db.execute(select(Zone.id).where(Zone.id == zone_id))
    if not zone_result.scalar_one_or_none():
        raise HTTPException(status_code=404, detail=f"Zone {zone_id} not found")

    result = await db.execute(
        text("SELECT * FROM get_zone_evidence(:zone_id)"),
        {"zone_id": zone_id},
    )
    rows = result.fetchall()
    return [EvidenceResponse(**_row_to_dict(r)) for r in rows]


# ============================================================
# GET /zones/{zone_id}/facilities — Facility access for a zone
# Joins zone_facility_access with facilities for a complete picture
# ============================================================
class FacilityAccessItem(FacilityResponse):
    """Extends FacilityResponse with access metrics."""
    distance_km: float | None = None
    estimated_travel_time_minutes: float | None = None
    accessibility_score: float | None = None
    road_status: str | None = None


@router.get(
    "/zones/{zone_id}/facilities",
    response_model=list[FacilityAccessItem],
    summary="Facilities accessible from a zone with distance/access metrics",
    tags=["Facilities"],
)
async def list_zone_facilities(zone_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    # Verify zone exists
    zone_result = await db.execute(select(Zone.id).where(Zone.id == zone_id))
    if not zone_result.scalar_one_or_none():
        raise HTTPException(status_code=404, detail=f"Zone {zone_id} not found")

    result = await db.execute(
        select(
            Facility.id,
            Facility.name,
            Facility.facility_type,
            Facility.address,
            Facility.capacity,
            Facility.status,
            Facility.event_id,
            Facility.extra_metadata,
            Facility.created_at,
            ZoneFacilityAccess.distance_km,
            ZoneFacilityAccess.estimated_travel_time_minutes,
            ZoneFacilityAccess.accessibility_score,
            ZoneFacilityAccess.road_status,
        )
        .join(ZoneFacilityAccess, ZoneFacilityAccess.facility_id == Facility.id)
        .where(ZoneFacilityAccess.zone_id == zone_id)
        .order_by(ZoneFacilityAccess.distance_km.asc().nullslast())
    )
    rows = result.fetchall()
    return [FacilityAccessItem(**_row_to_dict(r)) for r in rows]


# ============================================================
# GET /events/{event_id}/silent-zones — Silent high-risk zones
# ============================================================
@router.get(
    "/events/{event_id}/silent-zones",
    response_model=list[SilentHighRiskZoneResponse],
    summary="Get silent high-risk zones (high hazard/vulnerability with low communication)",
    tags=["AI Analysis"],
)
async def list_silent_zones(event_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    event_result = await db.execute(select(Event.id).where(Event.id == event_id))
    if not event_result.scalar_one_or_none():
        raise HTTPException(status_code=404, detail=f"Event {event_id} not found")

    result = await db.execute(
        text("SELECT * FROM get_silent_high_risk_zones(:event_id)"),
        {"event_id": event_id},
    )
    rows = result.fetchall()
    return [SilentHighRiskZoneResponse(**_row_to_dict(r)) for r in rows]


# ============================================================
# POST /analyze/{event_id} — Run full AI risk scoring pipeline
# ============================================================
@router.post(
    "/analyze/{event_id}",
    response_model=EventAIAnalysisResponse,
    summary="Run AI risk scoring, priority ranking, and explainability on an event",
    tags=["AI Analysis"],
)
async def run_ai_analysis(event_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    event_result = await db.execute(select(Event.id).where(Event.id == event_id))
    if not event_result.scalar_one_or_none():
        raise HTTPException(status_code=404, detail=f"Event {event_id} not found")

    # Fetch zones and their associated features
    result = await db.execute(
        select(
            Zone.id.label("zone_uuid"),
            Zone.zone_code.label("zone_id"),
            ZoneFeatures.hazard_score,
            ZoneFeatures.population_exposure,
            RescuePriority.silent_high_risk,
            VulnerabilityScore.vulnerability_score.label("existing_vulnerability_score"),
        )
        .outerjoin(ZoneFeatures, ZoneFeatures.zone_id == Zone.id)
        .outerjoin(RescuePriority, RescuePriority.zone_id == Zone.id)
        .outerjoin(VulnerabilityScore, VulnerabilityScore.zone_id == Zone.id)
        .where(Zone.event_id == event_id)
        .order_by(Zone.zone_code)
    )
    rows = result.fetchall()
    zones_data = [_row_to_dict(r) for r in rows]

    # Run AI pipeline
    ai_results = run_event_ai_analysis(zones_data)

    return EventAIAnalysisResponse(
        event_id=event_id,
        model_version="ResQVision-FloodVulnerability-v0.1-sih-demo",
        framework="python-rules",
        zones_analyzed=len(ai_results),
        results=[ZoneAIAnalysisResult(**r) for r in ai_results],
        generated_at=datetime.now(timezone.utc),
    )


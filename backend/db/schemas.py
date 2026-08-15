"""
ResQVision — Pydantic Schemas for FastAPI
==========================================
Response and request schemas for API endpoints.
These are separate from SQLAlchemy models to maintain clean separation.

IMPORTANT:
    Geometry fields are returned as GeoJSON dicts (not WKB).
    Use shapely + geoalchemy2's to_shape() to convert on the backend.
"""

import uuid
from datetime import datetime
from typing import Optional, Any
from pydantic import BaseModel, Field, ConfigDict, AliasChoices


# ============================================================
# BASE CONFIG
# ============================================================
class RVBaseModel(BaseModel):
    """Base model with ORM mode enabled for SQLAlchemy compatibility."""
    model_config = ConfigDict(from_attributes=True, populate_by_name=True)


# ============================================================
# EVENT SCHEMAS
# ============================================================
class EventBase(RVBaseModel):
    name: str
    disaster_type: str
    description: Optional[str] = None
    region: Optional[str] = None
    status: str = "active"
    start_time: Optional[datetime] = None
    end_time: Optional[datetime] = None


class EventResponse(EventBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


class EventListResponse(RVBaseModel):
    events: list[EventResponse]
    count: int


# ============================================================
# STUDY AREA SCHEMAS
# ============================================================
class StudyAreaResponse(RVBaseModel):
    id: uuid.UUID
    event_id: uuid.UUID
    name: str
    area_sq_km: Optional[float] = None
    created_at: datetime


# ============================================================
# ZONE SCHEMAS
# ============================================================
class ZoneBase(RVBaseModel):
    zone_code: str
    area_sq_km: Optional[float] = None


class ZoneResponse(ZoneBase):
    id: uuid.UUID
    event_id: uuid.UUID
    study_area_id: Optional[uuid.UUID] = None
    created_at: datetime
    updated_at: datetime


# ============================================================
# ZONE FEATURES SCHEMAS
# ============================================================
class ZoneFeaturesResponse(RVBaseModel):
    id: uuid.UUID
    zone_id: uuid.UUID
    hazard_score: Optional[float] = None
    population_exposure: Optional[int] = None
    vulnerable_population_indicator: Optional[float] = None
    road_accessibility_score: Optional[float] = None
    hospital_access_score: Optional[float] = None
    shelter_access_score: Optional[float] = None
    infrastructure_impact_score: Optional[float] = None
    connectivity_score: Optional[float] = None
    reporting_score: Optional[float] = None
    forecasted_hazard_growth: Optional[float] = None
    data_completeness_score: Optional[float] = None
    calculated_at: Optional[datetime] = None


# ============================================================
# VULNERABILITY SCORE SCHEMAS
# ============================================================
class VulnerabilityScoreResponse(RVBaseModel):
    id: uuid.UUID
    zone_id: uuid.UUID
    model_version_id: Optional[uuid.UUID] = None
    hazard_component: Optional[float] = None
    population_component: Optional[float] = None
    accessibility_component: Optional[float] = None
    medical_access_component: Optional[float] = None
    infrastructure_component: Optional[float] = None
    connectivity_component: Optional[float] = None
    vulnerability_score: float
    confidence_score: Optional[float] = None
    calculation_method: Optional[str] = None
    calculated_at: Optional[datetime] = None
    created_at: datetime


# ============================================================
# RESCUE PRIORITY SCHEMAS
# ============================================================
class RescuePriorityResponse(RVBaseModel):
    id: uuid.UUID
    event_id: uuid.UUID
    zone_id: uuid.UUID
    priority_rank: Optional[int] = None
    priority_level: str
    priority_score: Optional[float] = None
    silent_high_risk: bool = False
    recommended_action: Optional[str] = None
    confidence_score: Optional[float] = None
    generated_at: Optional[datetime] = None
    created_at: datetime


# ============================================================
# FACILITY SCHEMAS
# ============================================================
class FacilityResponse(RVBaseModel):
    id: uuid.UUID
    name: str
    facility_type: str
    address: Optional[str] = None
    capacity: Optional[int] = None
    status: str
    event_id: Optional[uuid.UUID] = None
    extra_metadata: Optional[dict] = Field(None, alias="extra_metadata")
    created_at: datetime


# ============================================================
# ZONE FACILITY ACCESS SCHEMAS
# ============================================================
class ZoneFacilityAccessResponse(RVBaseModel):
    id: uuid.UUID
    zone_id: uuid.UUID
    facility_id: uuid.UUID
    distance_km: Optional[float] = None
    estimated_travel_time_minutes: Optional[float] = None
    accessibility_score: Optional[float] = None
    road_status: Optional[str] = None
    calculated_at: Optional[datetime] = None


# ============================================================
# EVIDENCE SCHEMAS
# ============================================================
class EvidenceResponse(RVBaseModel):
    id: uuid.UUID = Field(..., validation_alias=AliasChoices("id", "evidence_id"))
    event_id: Optional[uuid.UUID] = None
    zone_id: Optional[uuid.UUID] = None
    evidence_type: str
    source: Optional[str] = None
    description: Optional[str] = None
    source_url: Optional[str] = None
    confidence_score: Optional[float] = None
    observed_at: Optional[datetime] = None
    created_at: Optional[datetime] = None


# ============================================================
# ZONE REPORT SCHEMAS
# ============================================================
class ZoneReportCreate(RVBaseModel):
    """Used for field submissions — no personal info collected."""
    zone_id: Optional[uuid.UUID] = None
    source_type: Optional[str] = None
    description: Optional[str] = None
    reported_at: Optional[datetime] = None
    metadata: Optional[dict] = None


class ZoneReportResponse(RVBaseModel):
    id: uuid.UUID
    zone_id: Optional[uuid.UUID] = None
    source_type: Optional[str] = None
    description: Optional[str] = None
    report_status: str
    verified: bool
    verification_notes: Optional[str] = None
    reported_at: Optional[datetime] = None
    created_at: datetime


# ============================================================
# HUMAN OVERRIDE SCHEMAS
# ============================================================
class HumanOverrideCreate(RVBaseModel):
    """Operator submits an override. operator_id is set from auth.uid() on backend."""
    event_id: Optional[uuid.UUID] = None
    zone_id: Optional[uuid.UUID] = None
    original_priority: Optional[str] = None
    new_priority: Optional[str] = None
    reason: str = Field(..., min_length=11, description="Mandatory justification for the override")


class HumanOverrideResponse(RVBaseModel):
    id: uuid.UUID
    event_id: Optional[uuid.UUID] = None
    zone_id: Optional[uuid.UUID] = None
    original_priority: Optional[str] = None
    new_priority: Optional[str] = None
    reason: str
    operator_id: Optional[uuid.UUID] = None
    created_at: datetime


# ============================================================
# CONNECTIVITY STATUS SCHEMAS
# ============================================================
class ConnectivityStatusResponse(RVBaseModel):
    id: uuid.UUID
    zone_id: Optional[uuid.UUID] = None
    connectivity_score: Optional[float] = None
    report_count: Optional[int] = None
    expected_report_count: Optional[int] = None
    communication_available: Optional[bool] = None
    source: Optional[str] = None
    observation_time: Optional[datetime] = None
    confidence_score: Optional[float] = None


# ============================================================
# PREDICTION SCHEMAS
# ============================================================
class PredictionResponse(RVBaseModel):
    id: uuid.UUID
    zone_id: Optional[uuid.UUID] = None
    model_version_id: Optional[uuid.UUID] = None
    current_risk_score: Optional[float] = None
    predicted_risk_score: Optional[float] = None
    prediction_horizon_hours: Optional[int] = None
    confidence_score: Optional[float] = None
    prediction_status: str
    predicted_at: Optional[datetime] = None
    created_at: datetime


# ============================================================
# MODEL VERSION SCHEMAS
# ============================================================
class ModelVersionResponse(RVBaseModel):
    id: uuid.UUID
    model_name: str
    model_type: Optional[str] = None
    version: str
    framework: Optional[str] = None
    description: Optional[str] = None
    metrics: Optional[dict] = None
    created_at: datetime


# ============================================================
# ZONE RISK OVERVIEW (from view)
# ============================================================
class ZoneRiskOverviewResponse(RVBaseModel):
    """Response schema for the zone_risk_overview view / get_zone_risk_overview()."""
    zone_id: uuid.UUID
    zone_code: str
    event_id: uuid.UUID
    hazard_score: Optional[float] = None
    population_exposure: Optional[int] = None
    vulnerable_population_indicator: Optional[float] = None
    road_accessibility_score: Optional[float] = None
    hospital_access_score: Optional[float] = None
    shelter_access_score: Optional[float] = None
    infrastructure_impact_score: Optional[float] = None
    connectivity_score: Optional[float] = None
    reporting_score: Optional[float] = None
    data_completeness_score: Optional[float] = None
    vulnerability_score: Optional[float] = None
    vulnerability_confidence: Optional[float] = None
    calculation_method: Optional[str] = None
    priority_rank: Optional[int] = None
    priority_level: Optional[str] = None
    silent_high_risk: Optional[bool] = None
    recommended_action: Optional[str] = None


# ============================================================
# SILENT HIGH-RISK ZONE (from view/function)
# ============================================================
class SilentHighRiskZoneResponse(RVBaseModel):
    """Response schema for silent_high_risk_zones view / get_silent_high_risk_zones()."""
    zone_id: uuid.UUID
    zone_code: str
    hazard_score: Optional[float] = None
    population_exposure: Optional[int] = None
    connectivity_score: Optional[float] = None
    reporting_score: Optional[float] = None
    vulnerability_score: Optional[float] = None
    priority_rank: Optional[int] = None
    # This field is a fixed, safe string — never implies confirmed entrapment
    risk_characterization: str = "high-risk zone with limited communication data"


# ============================================================
# AI ANALYSIS SCHEMAS
# ============================================================
class ZoneAIAnalysisResult(RVBaseModel):
    """Individual zone risk analysis result matching the AI pipeline."""
    zone_id: str
    zone_uuid: uuid.UUID
    priority_rank: int
    hazard_score: float
    population_exposure: int
    population_risk: float
    hazard_risk: float
    ai_risk_score: float
    ai_risk_level: str
    ai_silent_high_risk: bool
    ai_reasons: str
    ai_reasons_list: list[str]
    existing_vulnerability_score: Optional[float] = None


class EventAIAnalysisResponse(RVBaseModel):
    """Response returned when AI analysis is triggered on an event."""
    event_id: uuid.UUID
    model_version: str = "ResQVision-FloodVulnerability-v0.1-sih-demo"
    framework: str = "python-rules"
    zones_analyzed: int
    results: list[ZoneAIAnalysisResult]
    generated_at: datetime

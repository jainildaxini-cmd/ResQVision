"""
ResQVision — SQLAlchemy Async Database Models
=============================================
Maps to the PostgreSQL schema defined in supabase/migrations/.
Uses GeoAlchemy2 for PostGIS geometry columns.

USAGE:
    from backend.db.models import Event, Zone, VulnerabilityScore, ...

REQUIREMENTS:
    pip install sqlalchemy geoalchemy2 asyncpg

IMPORTANT:
    - Never hardcode credentials in this file.
    - DATABASE_URL is loaded from environment via session.py.
    - geometry columns use GeoAlchemy2's WKBElement for PostGIS compatibility.
"""

import uuid
from datetime import datetime
from typing import Optional, Any

from sqlalchemy import (
    UUID, Text, Numeric, Integer, Boolean, TIMESTAMP,
    ForeignKey, CheckConstraint, UniqueConstraint, text
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship
from geoalchemy2 import Geometry

from .session import Base


# ============================================================
# HELPER: Default UUID generator
# ============================================================
def _gen_uuid() -> uuid.UUID:
    return uuid.uuid4()


# ============================================================
# TABLE: events
# ============================================================
class Event(Base):
    __tablename__ = "events"
    __table_args__ = (
        CheckConstraint(
            "disaster_type IN ('urban_flood','earthquake','cyclone','wildfire','landslide')",
            name="events_disaster_type_check"
        ),
        CheckConstraint(
            "status IN ('active','resolved','monitoring','closed')",
            name="events_status_check"
        ),
        CheckConstraint(
            "end_time IS NULL OR end_time >= start_time",
            name="events_end_after_start"
        ),
    )

    id:             Mapped[uuid.UUID]          = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    name:           Mapped[str]                = mapped_column(Text, nullable=False)
    disaster_type:  Mapped[str]                = mapped_column(Text, nullable=False)
    description:    Mapped[Optional[str]]      = mapped_column(Text)
    region:         Mapped[Optional[str]]      = mapped_column(Text)
    status:         Mapped[str]                = mapped_column(Text, nullable=False, server_default="active")
    start_time:     Mapped[Optional[datetime]] = mapped_column(TIMESTAMP(timezone=True))
    end_time:       Mapped[Optional[datetime]] = mapped_column(TIMESTAMP(timezone=True))
    created_at:     Mapped[datetime]           = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))
    updated_at:     Mapped[datetime]           = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))

    # Relationships
    study_areas:      Mapped[list["StudyArea"]]      = relationship(back_populates="event", lazy="select")
    zones:            Mapped[list["Zone"]]            = relationship(back_populates="event", lazy="select")
    rescue_priorities: Mapped[list["RescuePriority"]] = relationship(back_populates="event", lazy="select")


# ============================================================
# TABLE: study_areas
# ============================================================
class StudyArea(Base):
    __tablename__ = "study_areas"

    id:          Mapped[uuid.UUID]          = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    event_id:    Mapped[uuid.UUID]          = mapped_column(UUID(as_uuid=True), ForeignKey("events.id", ondelete="RESTRICT"), nullable=False)
    name:        Mapped[str]               = mapped_column(Text, nullable=False)
    geometry:    Mapped[Any]               = mapped_column(Geometry("POLYGON", srid=4326), nullable=False)
    area_sq_km:  Mapped[Optional[float]]   = mapped_column(Numeric)
    created_at:  Mapped[datetime]          = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))
    updated_at:  Mapped[datetime]          = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))

    event: Mapped["Event"]      = relationship(back_populates="study_areas")
    zones: Mapped[list["Zone"]] = relationship(back_populates="study_area")


# ============================================================
# TABLE: zones
# ============================================================
class Zone(Base):
    __tablename__ = "zones"
    __table_args__ = (
        UniqueConstraint("event_id", "zone_code", name="zones_unique_code_per_event"),
    )

    id:             Mapped[uuid.UUID]          = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    event_id:       Mapped[uuid.UUID]          = mapped_column(UUID(as_uuid=True), ForeignKey("events.id", ondelete="RESTRICT"), nullable=False)
    study_area_id:  Mapped[Optional[uuid.UUID]]= mapped_column(UUID(as_uuid=True), ForeignKey("study_areas.id", ondelete="SET NULL"))
    zone_code:      Mapped[str]               = mapped_column(Text, nullable=False)
    geometry:       Mapped[Any]               = mapped_column(Geometry("POLYGON", srid=4326), nullable=False)
    area_sq_km:     Mapped[Optional[float]]   = mapped_column(Numeric)
    created_at:     Mapped[datetime]          = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))
    updated_at:     Mapped[datetime]          = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))

    event:                Mapped["Event"]                    = relationship(back_populates="zones")
    study_area:           Mapped[Optional["StudyArea"]]      = relationship(back_populates="zones")
    features:             Mapped[list["ZoneFeatures"]]       = relationship(back_populates="zone", cascade="all, delete-orphan")
    vulnerability_scores: Mapped[list["VulnerabilityScore"]] = relationship(back_populates="zone", cascade="all, delete-orphan")
    rescue_priorities:    Mapped[list["RescuePriority"]]     = relationship(back_populates="zone")
    evidence:             Mapped[list["Evidence"]]           = relationship(back_populates="zone")
    connectivity_statuses: Mapped[list["ConnectivityStatus"]] = relationship(back_populates="zone", cascade="all, delete-orphan")


# ============================================================
# TABLE: zone_features
# ============================================================
class ZoneFeatures(Base):
    __tablename__ = "zone_features"

    id:                              Mapped[uuid.UUID]          = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    zone_id:                         Mapped[uuid.UUID]          = mapped_column(UUID(as_uuid=True), ForeignKey("zones.id", ondelete="CASCADE"), nullable=False)
    hazard_score:                    Mapped[Optional[float]]    = mapped_column(Numeric)
    population_exposure:             Mapped[Optional[int]]      = mapped_column(Integer)
    vulnerable_population_indicator: Mapped[Optional[float]]    = mapped_column(Numeric)
    road_accessibility_score:        Mapped[Optional[float]]    = mapped_column(Numeric)
    hospital_access_score:           Mapped[Optional[float]]    = mapped_column(Numeric)
    shelter_access_score:            Mapped[Optional[float]]    = mapped_column(Numeric)
    infrastructure_impact_score:     Mapped[Optional[float]]    = mapped_column(Numeric)
    connectivity_score:              Mapped[Optional[float]]    = mapped_column(Numeric)
    reporting_score:                 Mapped[Optional[float]]    = mapped_column(Numeric)
    forecasted_hazard_growth:        Mapped[Optional[float]]    = mapped_column(Numeric)
    data_completeness_score:         Mapped[Optional[float]]    = mapped_column(Numeric)
    calculated_at:                   Mapped[Optional[datetime]] = mapped_column(TIMESTAMP(timezone=True))
    created_at:                      Mapped[datetime]           = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))
    updated_at:                      Mapped[datetime]           = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))

    zone: Mapped["Zone"] = relationship(back_populates="features")


# ============================================================
# TABLE: facilities
# ============================================================
class Facility(Base):
    __tablename__ = "facilities"
    __table_args__ = (
        CheckConstraint(
            "facility_type IN ('hospital','shelter','fire_station','police_station','emergency_center','other')",
            name="facilities_type_check"
        ),
        CheckConstraint(
            "status IN ('operational','damaged','closed','unknown')",
            name="facilities_status_check"
        ),
    )

    id:            Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    name:          Mapped[str]                = mapped_column(Text, nullable=False)
    facility_type: Mapped[str]                = mapped_column(Text, nullable=False)
    geometry:      Mapped[Any]                = mapped_column(Geometry("POINT", srid=4326), nullable=False)
    address:       Mapped[Optional[str]]      = mapped_column(Text)
    capacity:      Mapped[Optional[int]]      = mapped_column(Integer)
    status:        Mapped[str]                = mapped_column(Text, nullable=False, server_default="operational")
    event_id:      Mapped[Optional[uuid.UUID]]= mapped_column(UUID(as_uuid=True), ForeignKey("events.id", ondelete="SET NULL"))
    extra_metadata: Mapped[Optional[dict]]     = mapped_column("metadata", JSONB)
    created_at:    Mapped[datetime]           = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))
    updated_at:    Mapped[datetime]           = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))


# ============================================================
# TABLE: zone_facility_access
# ============================================================
class ZoneFacilityAccess(Base):
    __tablename__ = "zone_facility_access"
    __table_args__ = (
        UniqueConstraint("zone_id", "facility_id", name="zone_facility_access_unique"),
    )

    id:                            Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    zone_id:                       Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), ForeignKey("zones.id", ondelete="CASCADE"), nullable=False)
    facility_id:                   Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), ForeignKey("facilities.id", ondelete="CASCADE"), nullable=False)
    distance_km:                   Mapped[Optional[float]]     = mapped_column(Numeric)
    estimated_travel_time_minutes: Mapped[Optional[float]]     = mapped_column(Numeric)
    accessibility_score:           Mapped[Optional[float]]     = mapped_column(Numeric)
    road_status:                   Mapped[Optional[str]]       = mapped_column(Text)
    calculated_at:                 Mapped[Optional[datetime]]  = mapped_column(TIMESTAMP(timezone=True))


# ============================================================
# TABLE: satellite_imagery
# ============================================================
class SatelliteImagery(Base):
    __tablename__ = "satellite_imagery"

    id:                Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    event_id:          Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("events.id", ondelete="SET NULL"))
    study_area_id:     Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("study_areas.id", ondelete="SET NULL"))
    source:            Mapped[Optional[str]]       = mapped_column(Text)
    satellite:         Mapped[Optional[str]]       = mapped_column(Text)
    sensor:            Mapped[Optional[str]]       = mapped_column(Text)
    image_type:        Mapped[Optional[str]]       = mapped_column(Text)
    acquisition_time:  Mapped[Optional[datetime]]  = mapped_column(TIMESTAMP(timezone=True))
    file_url:          Mapped[Optional[str]]       = mapped_column(Text)
    thumbnail_url:     Mapped[Optional[str]]       = mapped_column(Text)
    cloud_cover:       Mapped[Optional[float]]     = mapped_column(Numeric)
    resolution_meters: Mapped[Optional[float]]     = mapped_column(Numeric)
    processing_status: Mapped[str]                 = mapped_column(Text, nullable=False, server_default="pending")
    extra_metadata:    Mapped[Optional[dict]]      = mapped_column("metadata", JSONB)
    created_at:        Mapped[datetime]            = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))


# ============================================================
# TABLE: model_versions
# ============================================================
class ModelVersion(Base):
    __tablename__ = "model_versions"
    __table_args__ = (
        UniqueConstraint("model_name", "version", name="model_versions_unique_name_version"),
    )

    id:           Mapped[uuid.UUID]       = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    model_name:   Mapped[str]            = mapped_column(Text, nullable=False)
    model_type:   Mapped[Optional[str]]  = mapped_column(Text)
    version:      Mapped[str]            = mapped_column(Text, nullable=False)
    framework:    Mapped[Optional[str]]  = mapped_column(Text)
    description:  Mapped[Optional[str]]  = mapped_column(Text)
    metrics:      Mapped[Optional[dict]] = mapped_column(JSONB)
    artifact_url: Mapped[Optional[str]]  = mapped_column(Text)
    created_at:   Mapped[datetime]       = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))


# ============================================================
# TABLE: affected_area_detections
# ============================================================
class AffectedAreaDetection(Base):
    __tablename__ = "affected_area_detections"

    id:                     Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    event_id:               Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("events.id", ondelete="SET NULL"))
    satellite_image_id:     Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("satellite_imagery.id", ondelete="SET NULL"))
    model_version_id:       Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("model_versions.id", ondelete="SET NULL"))
    affected_area_geometry: Mapped[Optional[Any]]       = mapped_column(Geometry("MULTIPOLYGON", srid=4326))
    affected_area_sq_km:    Mapped[Optional[float]]     = mapped_column(Numeric)
    confidence_score:       Mapped[Optional[float]]     = mapped_column(Numeric)
    detection_method:       Mapped[Optional[str]]       = mapped_column(Text)
    processing_time_ms:     Mapped[Optional[int]]       = mapped_column(Integer)
    created_at:             Mapped[datetime]            = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))


# ============================================================
# TABLE: vulnerability_scores
# ============================================================
class VulnerabilityScore(Base):
    __tablename__ = "vulnerability_scores"

    id:                       Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    zone_id:                  Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), ForeignKey("zones.id", ondelete="CASCADE"), nullable=False)
    model_version_id:         Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("model_versions.id", ondelete="SET NULL"))
    hazard_component:         Mapped[Optional[float]]     = mapped_column(Numeric)
    population_component:     Mapped[Optional[float]]     = mapped_column(Numeric)
    accessibility_component:  Mapped[Optional[float]]     = mapped_column(Numeric)
    medical_access_component: Mapped[Optional[float]]     = mapped_column(Numeric)
    infrastructure_component: Mapped[Optional[float]]     = mapped_column(Numeric)
    connectivity_component:   Mapped[Optional[float]]     = mapped_column(Numeric)
    vulnerability_score:      Mapped[float]               = mapped_column(Numeric, nullable=False)
    confidence_score:         Mapped[Optional[float]]     = mapped_column(Numeric)
    calculation_method:       Mapped[Optional[str]]       = mapped_column(Text)
    calculated_at:            Mapped[Optional[datetime]]  = mapped_column(TIMESTAMP(timezone=True))
    created_at:               Mapped[datetime]            = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))

    zone: Mapped["Zone"] = relationship(back_populates="vulnerability_scores")


# ============================================================
# TABLE: rescue_priorities
# ============================================================
class RescuePriority(Base):
    __tablename__ = "rescue_priorities"
    __table_args__ = (
        CheckConstraint(
            "priority_level IN ('critical','high','medium','low')",
            name="rescue_priorities_level_check"
        ),
    )

    id:                    Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    event_id:              Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), ForeignKey("events.id", ondelete="RESTRICT"), nullable=False)
    zone_id:               Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), ForeignKey("zones.id", ondelete="RESTRICT"), nullable=False)
    vulnerability_score_id: Mapped[Optional[uuid.UUID]]= mapped_column(UUID(as_uuid=True), ForeignKey("vulnerability_scores.id", ondelete="SET NULL"))
    priority_rank:         Mapped[Optional[int]]       = mapped_column(Integer)
    priority_level:        Mapped[str]                 = mapped_column(Text, nullable=False)
    priority_score:        Mapped[Optional[float]]     = mapped_column(Numeric)
    silent_high_risk:      Mapped[bool]                = mapped_column(Boolean, nullable=False, server_default="false")
    recommended_action:    Mapped[Optional[str]]       = mapped_column(Text)
    confidence_score:      Mapped[Optional[float]]     = mapped_column(Numeric)
    generated_at:          Mapped[Optional[datetime]]  = mapped_column(TIMESTAMP(timezone=True))
    created_at:            Mapped[datetime]            = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))

    event: Mapped["Event"] = relationship(back_populates="rescue_priorities")
    zone:  Mapped["Zone"]  = relationship(back_populates="rescue_priorities")


# ============================================================
# TABLE: connectivity_status
# ============================================================
class ConnectivityStatus(Base):
    __tablename__ = "connectivity_status"

    id:                     Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    zone_id:                Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("zones.id", ondelete="CASCADE"))
    connectivity_score:     Mapped[Optional[float]]     = mapped_column(Numeric)
    report_count:           Mapped[Optional[int]]       = mapped_column(Integer)
    expected_report_count:  Mapped[Optional[int]]       = mapped_column(Integer)
    communication_available: Mapped[Optional[bool]]     = mapped_column(Boolean)
    source:                 Mapped[Optional[str]]       = mapped_column(Text)
    observation_time:       Mapped[Optional[datetime]]  = mapped_column(TIMESTAMP(timezone=True))
    confidence_score:       Mapped[Optional[float]]     = mapped_column(Numeric)
    extra_metadata:         Mapped[Optional[dict]]      = mapped_column("metadata", JSONB)
    created_at:             Mapped[datetime]            = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))

    zone: Mapped[Optional["Zone"]] = relationship(back_populates="connectivity_statuses")


# ============================================================
# TABLE: evidence
# ============================================================
class Evidence(Base):
    __tablename__ = "evidence"
    __table_args__ = (
        CheckConstraint(
            "evidence_type IN ('satellite','population','road','hospital','shelter','infrastructure','connectivity','report','model','other')",
            name="evidence_type_check"
        ),
    )

    id:               Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    event_id:         Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("events.id", ondelete="SET NULL"))
    zone_id:          Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("zones.id", ondelete="SET NULL"))
    evidence_type:    Mapped[str]                 = mapped_column(Text, nullable=False)
    source:           Mapped[Optional[str]]       = mapped_column(Text)
    description:      Mapped[Optional[str]]       = mapped_column(Text)
    source_url:       Mapped[Optional[str]]       = mapped_column(Text)
    geometry:         Mapped[Optional[Any]]       = mapped_column(Geometry("GEOMETRY", srid=4326))
    confidence_score: Mapped[Optional[float]]     = mapped_column(Numeric)
    observed_at:      Mapped[Optional[datetime]]  = mapped_column(TIMESTAMP(timezone=True))
    created_at:       Mapped[datetime]            = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))

    zone: Mapped[Optional["Zone"]] = relationship(back_populates="evidence")


# ============================================================
# TABLE: predictions
# ============================================================
class Prediction(Base):
    __tablename__ = "predictions"

    id:                       Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    zone_id:                  Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("zones.id", ondelete="CASCADE"))
    model_version_id:         Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("model_versions.id", ondelete="SET NULL"))
    current_risk_score:       Mapped[Optional[float]]     = mapped_column(Numeric)
    predicted_risk_score:     Mapped[Optional[float]]     = mapped_column(Numeric)
    prediction_horizon_hours: Mapped[Optional[int]]       = mapped_column(Integer)
    confidence_score:         Mapped[Optional[float]]     = mapped_column(Numeric)
    prediction_status:        Mapped[str]                 = mapped_column(Text, nullable=False, server_default="pending")
    predicted_at:             Mapped[Optional[datetime]]  = mapped_column(TIMESTAMP(timezone=True))
    created_at:               Mapped[datetime]            = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))


# ============================================================
# TABLE: zone_reports
# ============================================================
class ZoneReport(Base):
    __tablename__ = "zone_reports"

    id:                 Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    zone_id:            Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("zones.id", ondelete="SET NULL"))
    source_type:        Mapped[Optional[str]]       = mapped_column(Text)
    description:        Mapped[Optional[str]]       = mapped_column(Text)
    report_status:      Mapped[str]                 = mapped_column(Text, nullable=False, server_default="pending")
    reported_at:        Mapped[Optional[datetime]]  = mapped_column(TIMESTAMP(timezone=True))
    verified:           Mapped[bool]                = mapped_column(Boolean, nullable=False, server_default="false")
    verification_notes: Mapped[Optional[str]]       = mapped_column(Text)
    location:           Mapped[Optional[Any]]       = mapped_column(Geometry("POINT", srid=4326))
    extra_metadata:     Mapped[Optional[dict]]      = mapped_column("metadata", JSONB)
    created_at:         Mapped[datetime]            = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))


# ============================================================
# TABLE: generated_reports
# ============================================================
class GeneratedReport(Base):
    __tablename__ = "generated_reports"

    id:           Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    event_id:     Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("events.id", ondelete="SET NULL"))
    report_type:  Mapped[Optional[str]]       = mapped_column(Text)
    title:        Mapped[Optional[str]]       = mapped_column(Text)
    summary:      Mapped[Optional[str]]       = mapped_column(Text)
    file_url:     Mapped[Optional[str]]       = mapped_column(Text)
    generated_by: Mapped[Optional[str]]       = mapped_column(Text)
    created_at:   Mapped[datetime]            = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))


# ============================================================
# TABLE: audit_logs
# ============================================================
class AuditLog(Base):
    __tablename__ = "audit_logs"
    __table_args__ = (
        CheckConstraint(
            "actor_type IN ('system','backend','operator','admin')",
            name="audit_logs_actor_type_check"
        ),
    )

    id:         Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    event_id:   Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("events.id", ondelete="SET NULL"))
    zone_id:    Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("zones.id", ondelete="SET NULL"))
    action:     Mapped[str]                = mapped_column(Text, nullable=False)
    actor_type: Mapped[Optional[str]]      = mapped_column(Text)
    actor_id:   Mapped[Optional[uuid.UUID]]= mapped_column(UUID(as_uuid=True))
    old_data:   Mapped[Optional[dict]]     = mapped_column(JSONB)
    new_data:   Mapped[Optional[dict]]     = mapped_column(JSONB)
    created_at: Mapped[datetime]           = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))


# ============================================================
# TABLE: human_overrides
# ============================================================
class HumanOverride(Base):
    __tablename__ = "human_overrides"
    __table_args__ = (
        CheckConstraint(
            "original_priority IN ('critical','high','medium','low')",
            name="human_overrides_orig_priority_check"
        ),
        CheckConstraint(
            "new_priority IN ('critical','high','medium','low')",
            name="human_overrides_new_priority_check"
        ),
    )

    id:                Mapped[uuid.UUID]           = mapped_column(UUID(as_uuid=True), primary_key=True, default=_gen_uuid)
    event_id:          Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("events.id", ondelete="SET NULL"))
    zone_id:           Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("zones.id", ondelete="SET NULL"))
    original_priority: Mapped[Optional[str]]       = mapped_column(Text)
    new_priority:      Mapped[Optional[str]]       = mapped_column(Text)
    reason:            Mapped[str]                 = mapped_column(Text, nullable=False)
    operator_id:       Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True))
    created_at:        Mapped[datetime]            = mapped_column(TIMESTAMP(timezone=True), server_default=text("NOW()"))

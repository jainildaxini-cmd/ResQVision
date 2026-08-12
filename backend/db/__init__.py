"""
ResQVision backend database package.

Import order matters for SQLAlchemy model registration:
    1. session (Base)
    2. models (all table classes)
"""
from .session import Base, get_db, engine, AsyncSessionLocal
from .models import (
    Event,
    StudyArea,
    Zone,
    ZoneFeatures,
    Facility,
    ZoneFacilityAccess,
    SatelliteImagery,
    ModelVersion,
    AffectedAreaDetection,
    VulnerabilityScore,
    RescuePriority,
    ConnectivityStatus,
    Evidence,
    Prediction,
    ZoneReport,
    GeneratedReport,
    AuditLog,
    HumanOverride,
)

__all__ = [
    "Base", "get_db", "engine", "AsyncSessionLocal",
    "Event", "StudyArea", "Zone", "ZoneFeatures",
    "Facility", "ZoneFacilityAccess",
    "SatelliteImagery", "ModelVersion", "AffectedAreaDetection",
    "VulnerabilityScore", "RescuePriority",
    "ConnectivityStatus", "Evidence", "Prediction",
    "ZoneReport", "GeneratedReport", "AuditLog", "HumanOverride",
]

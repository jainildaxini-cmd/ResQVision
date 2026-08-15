"""
ResQVision — Satellite Flood Detection Service Interface
=========================================================
Defines the service interface for future deep learning and computer vision
satellite flood detection models (e.g. SAR change detection, optical water segmentation).

NOTE: This is an extensible interface. No fake models or simulated inference
generators are implemented here. When trained model weights become available,
implement the `detect_flood_extent` method.
"""

from typing import Dict, Any, Optional
import uuid


class FloodDetectionService:
    """Interface for satellite-based flood extent detection algorithms."""

    def __init__(self, model_version: str = "ResQVision-FloodDetection-Interface"):
        self.model_version = model_version

    async def detect_flood_extent(
        self,
        satellite_image_id: uuid.UUID,
        image_metadata: Dict[str, Any],
    ) -> Optional[Dict[str, Any]]:
        """
        Process satellite scene metadata or raster data to detect flooded polygons.

        Returns:
            Dict with affected_area_sq_km, confidence_score, and detection_method
            or None if processing is not yet implemented for the given sensor.
        """
        # Clean interface stub — returns None when model is not attached
        return None

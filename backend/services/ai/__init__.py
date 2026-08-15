"""
ResQVision — AI & Decision-Support Services Layer
==================================================
Encapsulates all AI, machine learning, and rule-based decision-support logic.
Provides clean service interfaces for:
  - Vulnerability and risk scoring (scoring.py)
  - Silent high-risk zone detection (silent_risk.py)
  - Explainable AI reasons generation (explainability.py)
  - Satellite flood detection interfaces (detection.py)
  - Temporal risk prediction interfaces (prediction.py)

All AI outputs are decision-SUPPORT recommendations — NOT autonomous commands.
"""

from .scoring import calculate_zone_risk, run_event_ai_analysis
from .silent_risk import evaluate_silent_high_risk
from .explainability import generate_ai_reasons
from .detection import FloodDetectionService
from .prediction import RiskPredictionService

__all__ = [
    "calculate_zone_risk",
    "run_event_ai_analysis",
    "evaluate_silent_high_risk",
    "generate_ai_reasons",
    "FloodDetectionService",
    "RiskPredictionService",
]

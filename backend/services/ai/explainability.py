"""
ResQVision — Explainable AI Service
====================================
Generates structured, human-readable justifications and factor explanations
for zone risk levels and rescue priority rankings.

Directly implements the explainability rules from the ResQVision AI pipeline:
  - Hazard severity thresholds (>=80 Very High, >=60 High)
  - Population exposure risk thresholds (>=80 Very High, >=50 High)
  - Silent high-risk communication vulnerability context
  - Default baseline fallback for lower relative disaster risk
"""

from typing import List


def generate_ai_reasons(
    hazard_risk: float,
    population_risk: float,
    ai_silent_high_risk: bool,
) -> List[str]:
    """
    Generate list of explainable AI reason tags based on risk factors.

    Args:
        hazard_risk: Hazard score (0–100 scale)
        population_risk: Normalized population risk (0–100 scale)
        ai_silent_high_risk: Whether the zone has high risk + communication risk

    Returns:
        List of reason strings explaining the primary drivers of risk.
    """
    reasons = []

    # Hazard severity contribution
    if hazard_risk >= 80:
        reasons.append("Very high hazard severity")
    elif hazard_risk >= 60:
        reasons.append("High hazard severity")

    # Population exposure contribution
    if population_risk >= 80:
        reasons.append("Very high population exposure")
    elif population_risk >= 50:
        reasons.append("High population exposure")

    # Communication / silent risk contribution
    if ai_silent_high_risk:
        reasons.append("Communication risk with critical vulnerability")

    # Default fallback when no specific high-risk threshold is triggered
    if not reasons:
        reasons.append("Lower relative disaster risk")

    return reasons


def format_ai_reasons(reasons: List[str]) -> str:
    """Format the list of reasons into a clean semicolon-delimited string."""
    return "; ".join(reasons)

"""
ResQVision — AI Risk Scoring & Priority Engine
===============================================
Implements the rule-based risk scoring and rescue priority ranking baseline
from the ResQVision AI pipeline.

Formulas & Rules:
  1. Population Normalization:
       population_risk = (population_exposure / max(population_exposure)) * 100
  2. Hazard Risk:
       hazard_risk = hazard_score (0–100)
  3. AI Risk Score:
       ai_risk_score = round(0.70 * hazard_risk + 0.30 * population_risk, 1)
  4. Risk Level Categorization:
       >= 80.0 -> CRITICAL ('critical')
       >= 60.0 -> HIGH     ('high')
       >= 40.0 -> MODERATE ('medium')
       <  40.0 -> LOW      ('low')
  5. Priority Ranking:
       Zones ranked 1..N based on ai_risk_score descending.
  6. Silent High Risk:
       (ai_risk_score >= 80.0) and (silent_high_risk_indicator is True)
  7. Explainable Reasons:
       Automated factor justifications generated per zone.
"""

from typing import List, Dict, Any, Optional
import uuid

from .silent_risk import evaluate_silent_high_risk
from .explainability import generate_ai_reasons, format_ai_reasons


def get_risk_level_display(score: float) -> str:
    """Return uppercase risk level matching the AI notebook."""
    if score >= 80.0:
        return "CRITICAL"
    elif score >= 60.0:
        return "HIGH"
    elif score >= 40.0:
        return "MODERATE"
    else:
        return "LOW"


def get_db_priority_level(score: float) -> str:
    """Return lowercase risk level matching PostgreSQL check constraint ('critical','high','medium','low')."""
    if score >= 80.0:
        return "critical"
    elif score >= 60.0:
        return "high"
    elif score >= 40.0:
        return "medium"
    else:
        return "low"


def calculate_zone_risk(
    hazard_score: float,
    population_exposure: int,
    max_population_exposure: int,
    silent_high_risk_flag: bool = False,
) -> Dict[str, Any]:
    """
    Calculate risk metrics for a single zone given the population context.

    Args:
        hazard_score: Hazard severity score (0–100)
        population_exposure: Population count in this zone
        max_population_exposure: Maximum population exposure across all zones in the event
        silent_high_risk_flag: Whether the zone has limited connectivity data

    Returns:
        Dict containing normalized risk components, final score, levels, and reasons.
    """
    # 1. Normalize population exposure
    if max_population_exposure > 0:
        population_risk = (population_exposure / max_population_exposure) * 100.0
    else:
        population_risk = 0.0

    hazard_risk = float(hazard_score)

    # 2. Compute 70/30 composite score rounded to 1 decimal place
    ai_risk_score = round(0.70 * hazard_risk + 0.30 * population_risk, 1)

    # 3. Classify risk levels
    risk_level_display = get_risk_level_display(ai_risk_score)
    db_priority_level = get_db_priority_level(ai_risk_score)

    # 4. Evaluate silent high-risk flag
    ai_silent_high_risk = evaluate_silent_high_risk(ai_risk_score, silent_high_risk_flag)

    # 5. Generate explainable reasons
    reasons_list = generate_ai_reasons(hazard_risk, population_risk, ai_silent_high_risk)
    ai_reasons = format_ai_reasons(reasons_list)

    return {
        "hazard_risk": hazard_risk,
        "population_risk": population_risk,
        "ai_risk_score": ai_risk_score,
        "ai_risk_level": risk_level_display,
        "db_priority_level": db_priority_level,
        "ai_silent_high_risk": ai_silent_high_risk,
        "ai_reasons_list": reasons_list,
        "ai_reasons": ai_reasons,
    }


def run_event_ai_analysis(zones_data: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    """
    Execute the full AI risk analysis and rescue priority ranking across all zones of an event.

    Args:
        zones_data: List of dicts, each with keys:
            - 'zone_id': str (e.g. 'Z004')
            - 'zone_uuid': UUID or str
            - 'hazard_score': float (0–100)
            - 'population_exposure': int
            - 'silent_high_risk': bool (signal risk indicator)
            - 'existing_vulnerability_score': optional float

    Returns:
        List of processed zone dicts sorted by priority_rank (1..N).
    """
    if not zones_data:
        return []

    # 1. Determine maximum population exposure across all zones in the event
    max_pop = max((z.get("population_exposure") or 0) for z in zones_data)
    if max_pop <= 0:
        max_pop = 1

    # 2. Score each zone
    scored_zones = []
    for z in zones_data:
        hazard = float(z.get("hazard_score") or 0.0)
        pop = int(z.get("population_exposure") or 0)
        signal_flag = bool(z.get("silent_high_risk", False))

        metrics = calculate_zone_risk(
            hazard_score=hazard,
            population_exposure=pop,
            max_population_exposure=max_pop,
            silent_high_risk_flag=signal_flag,
        )

        zone_record = {
            "zone_id": str(z.get("zone_id", "")),
            "zone_uuid": str(z.get("zone_uuid", "")),
            "hazard_score": hazard,
            "population_exposure": pop,
            "existing_vulnerability_score": z.get("existing_vulnerability_score"),
            "population_risk": metrics["population_risk"],
            "hazard_risk": metrics["hazard_risk"],
            "ai_risk_score": metrics["ai_risk_score"],
            "ai_risk_level": metrics["ai_risk_level"],
            "db_priority_level": metrics["db_priority_level"],
            "ai_silent_high_risk": metrics["ai_silent_high_risk"],
            "ai_reasons_list": metrics["ai_reasons_list"],
            "ai_reasons": metrics["ai_reasons"],
        }
        scored_zones.append(zone_record)

    # 3. Sort by ai_risk_score descending to establish rescue priority ranking
    scored_zones.sort(key=lambda x: x["ai_risk_score"], reverse=True)

    # 4. Assign priority ranks 1..N
    for rank, zone in enumerate(scored_zones, start=1):
        zone["priority_rank"] = rank

    return scored_zones

"""
ResQVision — Silent High-Risk Detection Service
================================================
Identifies high-risk zones with communication/reporting blackouts.

CRITICAL DESIGN RULE:
  Absence of communication signals represents DATA UNCERTAINTY, NOT proof
  of confirmed trapped persons. A 'silent high risk' flag indicates a zone
  with severe modeled hazard/vulnerability where ground reporting is unavailable,
  requiring prioritized reconnaissance before deploying operational resources.
"""


def evaluate_silent_high_risk(
    ai_risk_score: float,
    signal_risk_flag: bool,
    critical_threshold: float = 80.0,
) -> bool:
    """
    Evaluate whether a zone meets the criteria for silent high risk.

    Criteria (from ResQVision AI pipeline):
      ai_risk_score >= 80 AND signal_risk_flag is True

    Args:
        ai_risk_score: Aggregated AI risk score (0–100)
        signal_risk_flag: Whether the zone has limited connectivity/reporting
        critical_threshold: Threshold score for critical severity (default 80.0)

    Returns:
        bool: True if the zone is high risk with communication vulnerability.
    """
    return bool(ai_risk_score >= critical_threshold and signal_risk_flag is True)

"""
ResQVision — AI Service Layer Unit Tests
========================================
Validates the Python AI service logic against the benchmark data from
mumbai_ai_input.csv and mumbai_ai_results.csv.
"""

import os
import sys
import unittest

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from backend.services.ai.scoring import calculate_zone_risk, run_event_ai_analysis
from backend.services.ai.silent_risk import evaluate_silent_high_risk
from backend.services.ai.explainability import generate_ai_reasons, format_ai_reasons


class TestAIServices(unittest.TestCase):

    def setUp(self):
        # Exact input data from mumbai_ai_input.csv
        self.input_zones = [
            {
                "zone_id": "Z004",
                "zone_uuid": "a4a4a4a4-0000-4000-a000-000000000004",
                "hazard_score": 92,
                "population_exposure": 31000,
                "existing_vulnerability_score": 89,
                "silent_high_risk": True,
            },
            {
                "zone_id": "Z001",
                "zone_uuid": "a1a1a1a1-0000-4000-a000-000000000001",
                "hazard_score": 88,
                "population_exposure": 24000,
                "existing_vulnerability_score": 82,
                "silent_high_risk": True,
            },
            {
                "zone_id": "Z007",
                "zone_uuid": "a7a7a7a7-0000-4000-a000-000000000007",
                "hazard_score": 70,
                "population_exposure": 15000,
                "existing_vulnerability_score": 70,
                "silent_high_risk": False,
            },
            {
                "zone_id": "Z002",
                "zone_uuid": "a2a2a2a2-0000-4000-a000-000000000002",
                "hazard_score": 75,
                "population_exposure": 18000,
                "existing_vulnerability_score": 65,
                "silent_high_risk": False,
            },
            {
                "zone_id": "Z003",
                "zone_uuid": "a3a3a3a3-0000-4000-a000-000000000003",
                "hazard_score": 55,
                "population_exposure": 12000,
                "existing_vulnerability_score": 44,
                "silent_high_risk": False,
            },
            {
                "zone_id": "Z005",
                "zone_uuid": "a5a5a5a5-0000-4000-a000-000000000005",
                "hazard_score": 48,
                "population_exposure": 9500,
                "existing_vulnerability_score": 35,
                "silent_high_risk": False,
            },
            {
                "zone_id": "Z006",
                "zone_uuid": "a6a6a6a6-0000-4000-a000-000000000006",
                "hazard_score": 32,
                "population_exposure": 7000,
                "existing_vulnerability_score": 26,
                "silent_high_risk": False,
            },
        ]

    def test_run_event_ai_analysis_benchmark(self):
        """Verify that run_event_ai_analysis matches mumbai_ai_results.csv 100%."""
        results = run_event_ai_analysis(self.input_zones)

        # Expected benchmark from mumbai_ai_results.csv
        expected = [
            {
                "priority_rank": 1,
                "zone_id": "Z004",
                "zone_uuid": "a4a4a4a4-0000-4000-a000-000000000004",
                "ai_risk_score": 94.4,
                "ai_risk_level": "CRITICAL",
                "ai_silent_high_risk": True,
                "ai_reasons": "Very high hazard severity; Very high population exposure; Communication risk with critical vulnerability",
            },
            {
                "priority_rank": 2,
                "zone_id": "Z001",
                "zone_uuid": "a1a1a1a1-0000-4000-a000-000000000001",
                "ai_risk_score": 84.8,
                "ai_risk_level": "CRITICAL",
                "ai_silent_high_risk": True,
                "ai_reasons": "Very high hazard severity; High population exposure; Communication risk with critical vulnerability",
            },
            {
                "priority_rank": 3,
                "zone_id": "Z002",
                "zone_uuid": "a2a2a2a2-0000-4000-a000-000000000002",
                "ai_risk_score": 69.9,
                "ai_risk_level": "HIGH",
                "ai_silent_high_risk": False,
                "ai_reasons": "High hazard severity; High population exposure",
            },
            {
                "priority_rank": 4,
                "zone_id": "Z007",
                "zone_uuid": "a7a7a7a7-0000-4000-a000-000000000007",
                "ai_risk_score": 63.5,
                "ai_risk_level": "HIGH",
                "ai_silent_high_risk": False,
                "ai_reasons": "High hazard severity",
            },
            {
                "priority_rank": 5,
                "zone_id": "Z003",
                "zone_uuid": "a3a3a3a3-0000-4000-a000-000000000003",
                "ai_risk_score": 50.1,
                "ai_risk_level": "MODERATE",
                "ai_silent_high_risk": False,
                "ai_reasons": "Lower relative disaster risk",
            },
            {
                "priority_rank": 6,
                "zone_id": "Z005",
                "zone_uuid": "a5a5a5a5-0000-4000-a000-000000000005",
                "ai_risk_score": 42.8,
                "ai_risk_level": "MODERATE",
                "ai_silent_high_risk": False,
                "ai_reasons": "Lower relative disaster risk",
            },
            {
                "priority_rank": 7,
                "zone_id": "Z006",
                "zone_uuid": "a6a6a6a6-0000-4000-a000-000000000006",
                "ai_risk_score": 29.2,
                "ai_risk_level": "LOW",
                "ai_silent_high_risk": False,
                "ai_reasons": "Lower relative disaster risk",
            },
        ]

        self.assertEqual(len(results), len(expected))

        for actual, exp in zip(results, expected):
            self.assertEqual(actual["priority_rank"], exp["priority_rank"])
            self.assertEqual(actual["zone_id"], exp["zone_id"])
            self.assertEqual(actual["zone_uuid"], exp["zone_uuid"])
            self.assertEqual(actual["ai_risk_score"], exp["ai_risk_score"])
            self.assertEqual(actual["ai_risk_level"], exp["ai_risk_level"])
            self.assertEqual(actual["ai_silent_high_risk"], exp["ai_silent_high_risk"])
            self.assertEqual(actual["ai_reasons"], exp["ai_reasons"])

    def test_single_zone_calculation(self):
        """Test single zone calculations with specific edge values."""
        # Zone with 0 population
        res = calculate_zone_risk(hazard_score=50.0, population_exposure=0, max_population_exposure=1000)
        self.assertEqual(res["hazard_risk"], 50.0)
        self.assertEqual(res["population_risk"], 0.0)
        self.assertEqual(res["ai_risk_score"], 35.0)
        self.assertEqual(res["ai_risk_level"], "LOW")
        self.assertEqual(res["db_priority_level"], "low")

    def test_silent_risk_evaluation(self):
        """Test silent high-risk condition boundaries."""
        self.assertTrue(evaluate_silent_high_risk(80.0, True))
        self.assertTrue(evaluate_silent_high_risk(94.4, True))
        self.assertFalse(evaluate_silent_high_risk(79.9, True))
        self.assertFalse(evaluate_silent_high_risk(90.0, False))

    def test_explainability_formatting(self):
        """Test reasons generation and string joining."""
        reasons = generate_ai_reasons(hazard_risk=85.0, population_risk=90.0, ai_silent_high_risk=True)
        formatted = format_ai_reasons(reasons)
        self.assertEqual(
            formatted,
            "Very high hazard severity; Very high population exposure; Communication risk with critical vulnerability"
        )


if __name__ == "__main__":
    unittest.main()

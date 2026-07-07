import XCTest
@testable import PoseFinder

final class PoseRuleEvaluatorTests: XCTestCase {
    private func makeRule() -> ExerciseRule {
        ExerciseRule(
            exerciseID: "squat_basic", version: "1.0.0", view: "side",
            phases: [
                PoseRulePhase(phase: "start", conditions: [
                    PoseRuleCondition(metric: "knee_angle", operator: "between", min: 150, max: 180, ideal: nil, acceptable: nil)
                ]),
                PoseRulePhase(phase: "bottom", conditions: [
                    PoseRuleCondition(metric: "knee_angle", operator: "between", min: nil, max: nil, ideal: [35, 55], acceptable: [30, 70])
                ]),
                PoseRulePhase(phase: "end", conditions: [
                    PoseRuleCondition(metric: "knee_angle", operator: "between", min: 150, max: 180, ideal: nil, acceptable: nil)
                ])
            ],
            repCount: PoseRuleRepCount(sequence: ["start", "bottom", "start"], minDurationMs: 800, maxDurationMs: 6000),
            qualityRules: [
                PoseQualityRule(ruleID: "too_shallow", label: "しゃがみが浅いです", metric: "knee_angle_at_bottom", operator: "greater_than", value: 100, severity: "warning")
            ],
            scoring: PoseRuleScoring(form: 60, rangeOfMotion: 25, tempo: 10, stability: 5)
        )
    }

    func testEvaluate_matchesStartPhase_withinMinMax() {
        let metrics = PoseRuleMetrics(kneeAngle: 170, hipAngle: 170)
        let result = PoseRuleEvaluator().evaluate(metrics: metrics, rule: makeRule())

        XCTAssertEqual(result.phase, "start")
    }

    func testEvaluate_matchesBottomPhase_withinAcceptableRange() {
        let metrics = PoseRuleMetrics(kneeAngle: 65, hipAngle: 65)
        let result = PoseRuleEvaluator().evaluate(metrics: metrics, rule: makeRule())

        XCTAssertEqual(result.phase, "bottom")
    }

    func testEvaluate_matchesBottomPhase_withinIdealRange() {
        let metrics = PoseRuleMetrics(kneeAngle: 45, hipAngle: 45)
        let result = PoseRuleEvaluator().evaluate(metrics: metrics, rule: makeRule())

        XCTAssertEqual(result.phase, "bottom")
    }

    func testEvaluate_noPhaseMatches_outsideAllRanges() {
        let metrics = PoseRuleMetrics(kneeAngle: 110, hipAngle: 110)
        let result = PoseRuleEvaluator().evaluate(metrics: metrics, rule: makeRule())

        XCTAssertNil(result.phase)
        XCTAssertFalse(result.isOK)
    }

    func testEvaluate_qualityRuleFires_whenBottomMetricSupplied() {
        let metrics = PoseRuleMetrics(kneeAngle: 45, hipAngle: 45,
                                       kneeAngleAtBottom: 110, hipAngleAtBottom: 45)
        let result = PoseRuleEvaluator().evaluate(metrics: metrics, rule: makeRule())

        XCTAssertEqual(result.feedbackMessages, ["しゃがみが浅いです"])
        XCTAssertFalse(result.isOK)
    }

    func testEvaluate_qualityRuleDoesNotFire_whenBottomMetricMissing() {
        // Regression: without kneeAngleAtBottom supplied, the "too_shallow"
        // quality rule must not fall back to the live knee angle, otherwise
        // an upright pose (knee ~170°) would misfire every frame.
        let metrics = PoseRuleMetrics(kneeAngle: 170, hipAngle: 170)
        let result = PoseRuleEvaluator().evaluate(metrics: metrics, rule: makeRule())

        XCTAssertTrue(result.feedbackMessages.isEmpty)
    }

    func testEvaluate_uprightPose_isOKWithFullScore() {
        let metrics = PoseRuleMetrics(kneeAngle: 170, hipAngle: 170)
        let result = PoseRuleEvaluator().evaluate(metrics: metrics, rule: makeRule())

        XCTAssertTrue(result.isOK)
        XCTAssertEqual(result.scoreMultiplier, 1.0)
    }

    func testPenaltyRatio_appliesPhaseMismatchPenalty() {
        let metrics = PoseRuleMetrics(kneeAngle: 110, hipAngle: 110)
        let result = PoseRuleEvaluator().evaluate(metrics: metrics, rule: makeRule())

        // total = 100, rangeOfMotion = 25 -> rangePenalty = 0.25 per feedback item.
        // No feedback fires here (no bottom metrics supplied), so only the
        // phase-mismatch penalty (0.1) applies.
        XCTAssertEqual(result.scoreMultiplier, 0.9, accuracy: 0.0001)
    }

    func testPenaltyRatio_clampsToMaximumFifty() {
        var rule = makeRule()
        rule = ExerciseRule(
            exerciseID: rule.exerciseID, version: rule.version, view: rule.view,
            phases: rule.phases, repCount: rule.repCount,
            qualityRules: [
                PoseQualityRule(ruleID: "too_shallow", label: "しゃがみが浅いです", metric: "knee_angle_at_bottom", operator: "greater_than", value: 100, severity: "warning"),
                PoseQualityRule(ruleID: "too_deep", label: "しゃがみすぎです", metric: "hip_angle_at_bottom", operator: "less_than", value: 200, severity: "warning")
            ],
            scoring: rule.scoring
        )

        let metrics = PoseRuleMetrics(kneeAngle: 110, hipAngle: 110,
                                       kneeAngleAtBottom: 110, hipAngleAtBottom: 90)
        let result = PoseRuleEvaluator().evaluate(metrics: metrics, rule: rule)

        XCTAssertEqual(result.scoreMultiplier, 0.5, accuracy: 0.0001)
    }
}

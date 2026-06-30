// 目的: 姿勢角度指標をJSONルールへ照合して評価結果を返す。
// 入出力: 膝角度・股関節角度、ExerciseRule、評価結果。
// 依存: Foundation。
// 副作用: なし。

import Foundation

// --- Pose Rule Evaluation ---

/// 評価対象の姿勢角度指標を表す。
struct PoseRuleMetrics {
    let kneeAngle: Double
    let hipAngle: Double
    let kneeAngleAtBottom: Double?
    let hipAngleAtBottom: Double?

    init(kneeAngle: Double,
         hipAngle: Double,
         kneeAngleAtBottom: Double? = nil,
         hipAngleAtBottom: Double? = nil) {
        self.kneeAngle = kneeAngle
        self.hipAngle = hipAngle
        self.kneeAngleAtBottom = kneeAngleAtBottom
        self.hipAngleAtBottom = hipAngleAtBottom
    }
}

/// JSONルール照合後の評価結果を表す。
struct PoseRuleEvaluationResult {
    let isOK: Bool
    let phase: String?
    let scoreMultiplier: Double
    let feedbackMessages: [String]
}

/// 姿勢角度指標を運動ルールへ照合する。
final class PoseRuleEvaluator {
    /// 姿勢角度指標を評価し、成立フェーズとフィードバックを返す。
    /// - Parameters:
    ///   - metrics: 評価対象の角度指標。
    ///   - rule: JSONから読み込んだ運動ルール。
    /// - Returns: 評価結果。
    func evaluate(metrics: PoseRuleMetrics, rule: ExerciseRule) -> PoseRuleEvaluationResult {
        let matchedPhase = rule.phases.first { phase in
            phase.conditions.allSatisfy { condition in
                evaluate(condition: condition, metrics: metrics)
            }
        }

        let feedbackMessages = rule.qualityRules.compactMap { qualityRule in
            evaluate(qualityRule: qualityRule, metrics: metrics) ? qualityRule.label : nil
        }

        let isOK = matchedPhase != nil && feedbackMessages.isEmpty
        let multiplier = isOK ? 1.0 : max(0.0, 1.0 - penaltyRatio(rule: rule,
                                                                   feedbackCount: feedbackMessages.count,
                                                                   hasMatchedPhase: matchedPhase != nil))

        return PoseRuleEvaluationResult(isOK: isOK,
                                        phase: matchedPhase?.phase,
                                        scoreMultiplier: multiplier,
                                        feedbackMessages: feedbackMessages)
    }

    private func evaluate(condition: PoseRuleCondition, metrics: PoseRuleMetrics) -> Bool {
        guard condition.operator == "between",
              let value = metricValue(condition.metric, metrics: metrics) else {
            return false
        }

        if let min = condition.min, let max = condition.max {
            return (min...max).contains(value)
        }

        if let acceptable = condition.acceptable, acceptable.count == 2 {
            return (acceptable[0]...acceptable[1]).contains(value)
        }

        if let ideal = condition.ideal, ideal.count == 2 {
            return (ideal[0]...ideal[1]).contains(value)
        }

        return false
    }

    private func evaluate(qualityRule: PoseQualityRule, metrics: PoseRuleMetrics) -> Bool {
        guard let value = metricValue(qualityRule.metric, metrics: metrics) else {
            return false
        }

        switch qualityRule.operator {
        case "greater_than":
            return value > qualityRule.value
        case "less_than":
            return value < qualityRule.value
        default:
            return false
        }
    }

    private func metricValue(_ metric: String, metrics: PoseRuleMetrics) -> Double? {
        switch metric {
        case "knee_angle":
            return metrics.kneeAngle
        case "hip_angle":
            return metrics.hipAngle
        case "knee_angle_at_bottom":
            return metrics.kneeAngleAtBottom ?? metrics.kneeAngle
        case "hip_angle_at_bottom":
            return metrics.hipAngleAtBottom ?? metrics.hipAngle
        default:
            return nil
        }
    }

    private func penaltyRatio(rule: ExerciseRule, feedbackCount: Int, hasMatchedPhase: Bool) -> Double {
        let total = rule.scoring.form + rule.scoring.rangeOfMotion + rule.scoring.tempo + rule.scoring.stability
        guard total > 0 else {
            return 0.0
        }

        let phasePenalty = hasMatchedPhase ? 0.0 : 0.1
        let rangePenalty = rule.scoring.rangeOfMotion / total
        return min(0.5, phasePenalty + (rangePenalty * Double(feedbackCount)))
    }
}

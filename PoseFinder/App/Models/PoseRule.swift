// 目的: 姿勢評価ルールJSONをSwiftの型として表現する。
// 入出力: Bundle内JSONからdecodeした運動ルール。
// 依存: Foundation。
// 副作用: なし。

import Foundation

// --- Exercise Rule Models ---

/// 運動ごとの姿勢評価ルールを表す。
struct ExerciseRule: Codable {
    let exerciseID: String
    let version: String
    let view: String
    let phases: [PoseRulePhase]
    let repCount: PoseRuleRepCount
    let qualityRules: [PoseQualityRule]
    let scoring: PoseRuleScoring

    enum CodingKeys: String, CodingKey {
        case exerciseID = "exercise_id"
        case version
        case view
        case phases
        case repCount = "rep_count"
        case qualityRules = "quality_rules"
        case scoring
    }
}

/// フェーズごとの成立条件を表す。
struct PoseRulePhase: Codable {
    let phase: String
    let conditions: [PoseRuleCondition]
}

/// 姿勢指標に対する判定条件を表す。
struct PoseRuleCondition: Codable {
    let metric: String
    let `operator`: String
    let min: Double?
    let max: Double?
    let ideal: [Double]?
    let acceptable: [Double]?
}

/// レップカウント用のフェーズ遷移条件を表す。
struct PoseRuleRepCount: Codable {
    let sequence: [String]
    let minDurationMs: Int
    let maxDurationMs: Int

    enum CodingKeys: String, CodingKey {
        case sequence
        case minDurationMs = "min_duration_ms"
        case maxDurationMs = "max_duration_ms"
    }
}

/// 品質フィードバック用のルールを表す。
struct PoseQualityRule: Codable {
    let ruleID: String
    let label: String
    let metric: String
    let `operator`: String
    let value: Double
    let severity: String

    enum CodingKeys: String, CodingKey {
        case ruleID = "rule_id"
        case label
        case metric
        case `operator`
        case value
        case severity
    }
}

/// スコア配点を表す。
struct PoseRuleScoring: Codable {
    let form: Double
    let rangeOfMotion: Double
    let tempo: Double
    let stability: Double

    enum CodingKeys: String, CodingKey {
        case form
        case rangeOfMotion = "range_of_motion"
        case tempo
        case stability
    }
}

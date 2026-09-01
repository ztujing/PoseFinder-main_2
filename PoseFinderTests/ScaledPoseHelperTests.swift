// 目的: `ScaledPoseHelper.applyRuleScoreIfNeeded` のルール適用有無・スコア反映を検証する。
// 入出力: `exerciseRule` の有無、`Pose`（関節位置・isValid）、baseScore、反映後のスコア。
// 依存: XCTest、CoreGraphics、`PoseFinder`（@testable）。
// 副作用: なし。

import XCTest
import CoreGraphics
@testable import PoseFinder

final class ScaledPoseHelperTests: XCTestCase {
    private func makeRule() -> ExerciseRule {
        ExerciseRule(
            exerciseID: "squat_basic", version: "1.0.0", view: "side",
            phases: [
                PoseRulePhase(phase: "start", conditions: [
                    PoseRuleCondition(metric: "knee_angle", operator: "between", min: 150, max: 180, ideal: nil, acceptable: nil),
                    PoseRuleCondition(metric: "hip_angle", operator: "between", min: 150, max: 180, ideal: nil, acceptable: nil)
                ])
            ],
            repCount: PoseRuleRepCount(sequence: ["start"], minDurationMs: 800, maxDurationMs: 6000),
            qualityRules: [],
            scoring: PoseRuleScoring(form: 60, rangeOfMotion: 25, tempo: 10, stability: 5)
        )
    }

    /// 膝・股関節ともにほぼ一直線（180度）の直立姿勢を模したPoseを作る。
    private func makeUprightStudentPose() -> Pose {
        var pose = Pose()
        pose[.rightHip].position = CGPoint(x: 0, y: -100)
        pose[.rightHip].isValid = true
        pose[.rightKnee].position = CGPoint(x: 0, y: 0)
        pose[.rightKnee].isValid = true
        pose[.rightAnkle].position = CGPoint(x: 0, y: 100)
        pose[.rightAnkle].isValid = true
        pose[.rightShoulder].position = CGPoint(x: 0, y: -200)
        pose[.rightShoulder].isValid = true

        pose[.leftHip].position = CGPoint(x: 0, y: -100)
        pose[.leftHip].isValid = true
        pose[.leftKnee].position = CGPoint(x: 0, y: 0)
        pose[.leftKnee].isValid = true
        pose[.leftAnkle].position = CGPoint(x: 0, y: 100)
        pose[.leftAnkle].isValid = true
        pose[.leftShoulder].position = CGPoint(x: 0, y: -200)
        pose[.leftShoulder].isValid = true
        return pose
    }

    /// 膝・股関節ともに直角に近い姿勢（どのphase条件にも合致しない）を模したPoseを作る。
    private func makeBentStudentPose() -> Pose {
        var pose = Pose()
        pose[.rightHip].position = CGPoint(x: -100, y: -100)
        pose[.rightHip].isValid = true
        pose[.rightKnee].position = CGPoint(x: 0, y: -100)
        pose[.rightKnee].isValid = true
        pose[.rightAnkle].position = CGPoint(x: 0, y: 0)
        pose[.rightAnkle].isValid = true
        pose[.rightShoulder].position = CGPoint(x: -100, y: -200)
        pose[.rightShoulder].isValid = true

        pose[.leftHip].position = CGPoint(x: -100, y: -100)
        pose[.leftHip].isValid = true
        pose[.leftKnee].position = CGPoint(x: 0, y: -100)
        pose[.leftKnee].isValid = true
        pose[.leftAnkle].position = CGPoint(x: 0, y: 0)
        pose[.leftAnkle].isValid = true
        pose[.leftShoulder].position = CGPoint(x: -100, y: -200)
        pose[.leftShoulder].isValid = true
        return pose
    }

    func testApplyRuleScoreIfNeeded_returnsBaseScore_whenExerciseRuleIsNil() {
        let helper = ScaledPoseHelper(teacherPose: Pose(), studentPose: makeUprightStudentPose(), exerciseRule: nil)

        XCTAssertEqual(helper.applyRuleScoreIfNeeded(baseScore: 0.8), 0.8)
    }

    func testApplyRuleScoreIfNeeded_returnsBaseScore_whenMetricsUnavailable() {
        // デフォルトのPose()は全関節isValid=falseのため、角度指標を算出できない。
        let helper = ScaledPoseHelper(teacherPose: Pose(), studentPose: Pose(), exerciseRule: makeRule())

        XCTAssertEqual(helper.applyRuleScoreIfNeeded(baseScore: 0.8), 0.8)
    }

    func testApplyRuleScoreIfNeeded_keepsBaseScore_whenPhaseMatches() {
        let helper = ScaledPoseHelper(teacherPose: Pose(), studentPose: makeUprightStudentPose(), exerciseRule: makeRule())

        XCTAssertEqual(helper.applyRuleScoreIfNeeded(baseScore: 0.8), 0.8, accuracy: 0.0001)
    }

    func testApplyRuleScoreIfNeeded_appliesPenalty_whenPhaseMismatches() {
        let helper = ScaledPoseHelper(teacherPose: Pose(), studentPose: makeBentStudentPose(), exerciseRule: makeRule())

        let result = helper.applyRuleScoreIfNeeded(baseScore: 0.8)

        XCTAssertLessThan(result, 0.8)
    }
}

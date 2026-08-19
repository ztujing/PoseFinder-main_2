// 目的: `PoseRuleLocalDataSource` のBundleからのルール読み込み結果を検証する。
// 入出力: メニューID（exerciseID）、読み込んだ `ExerciseRule` または送出エラー。
// 依存: XCTest、`PoseFinder`（@testable）。
// 副作用: なし。

import XCTest
@testable import PoseFinder

final class PoseRuleLocalDataSourceTests: XCTestCase {
    var dataSource: PoseRuleLocalDataSource!

    override func setUp() {
        super.setUp()
        dataSource = PoseRuleLocalDataSource()
    }

    func testLoadRule_squat_returnsSquatRule() throws {
        let rule = try dataSource.loadRule(exerciseID: "squat")
        XCTAssertEqual(rule.exerciseID, "squat_basic")
    }

    func testLoadRule_squatBasic_returnsSquatRule() throws {
        let rule = try dataSource.loadRule(exerciseID: "squat_basic")
        XCTAssertEqual(rule.exerciseID, "squat_basic")
    }

    func testLoadRule_plank_throwsResourceNotFound() {
        XCTAssertThrowsError(try dataSource.loadRule(exerciseID: "plank")) { error in
            guard case PoseRuleLocalDataSourceError.resourceNotFound = error else {
                XCTFail("expected resourceNotFound, got \(error)")
                return
            }
        }
    }

    func testLoadRule_pushup_throwsResourceNotFound() {
        XCTAssertThrowsError(try dataSource.loadRule(exerciseID: "pushup")) { error in
            guard case PoseRuleLocalDataSourceError.resourceNotFound = error else {
                XCTFail("expected resourceNotFound, got \(error)")
                return
            }
        }
    }
}

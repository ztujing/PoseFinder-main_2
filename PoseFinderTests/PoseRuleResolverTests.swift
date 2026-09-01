// 目的: `PoseRuleResolver` によるメニューID→`ExerciseRule?` の解決結果（legacyフォールバック含む）を検証する。
// 入出力: メニューID、legacyフォールバック用メニューID、解決された `ExerciseRule?`。
// 依存: XCTest、`PoseFinder`（@testable）。
// 副作用: なし。

import XCTest
@testable import PoseFinder

final class PoseRuleResolverTests: XCTestCase {
    func testResolve_squat_returnsNonNilRule() {
        let resolver = PoseRuleResolver()

        XCTAssertNotNil(resolver.resolve(menuID: "squat"))
    }

    func testResolve_plank_returnsNil() {
        let resolver = PoseRuleResolver()

        XCTAssertNil(resolver.resolve(menuID: "plank"))
    }

    func testResolve_pushup_returnsNil() {
        let resolver = PoseRuleResolver()

        XCTAssertNil(resolver.resolve(menuID: "pushup"))
    }

    func testResolve_nilMenuID_returnsNil() {
        let resolver = PoseRuleResolver()

        XCTAssertNil(resolver.resolve(menuID: nil))
    }

    func testResolve_nilMenuID_withLegacyFallback_returnsFallbackRule() {
        let resolver = PoseRuleResolver()

        let rule = resolver.resolve(menuID: nil, legacyFallbackMenuID: "squat")

        XCTAssertEqual(rule?.exerciseID, "squat_basic")
    }

    func testResolve_nonNilMenuID_ignoresLegacyFallback() {
        // menuIDが明示されている場合はlegacyFallbackMenuIDを無視する。
        // ルール未整備メニュー（plank）がフォールバック先の評価を誤って受けないことを保証する。
        let resolver = PoseRuleResolver()

        let rule = resolver.resolve(menuID: "plank", legacyFallbackMenuID: "squat")

        XCTAssertNil(rule)
    }
}

// 目的: メニューIDに対応する姿勢評価ルールを解決する。
// 入出力: メニューID（と任意のlegacyフォールバック用メニューID）、`ExerciseRule?`。
// 依存: Foundation、`PoseRuleLocalDataSource`。
// 副作用: ルール読み込み失敗（decodingFailed/loadingFailed）時に警告ログを出力する。

import Foundation

/// メニューIDから対応する `ExerciseRule` を解決する。
/// ルール未整備メニュー（`resourceNotFound`）は想定内として `nil` を返し、
/// JSON破損等（`decodingFailed` / `loadingFailed`）は警告ログを出したうえで `nil` を返す。
struct PoseRuleResolver {
    private let dataSource: PoseRuleLocalDataSource

    init(dataSource: PoseRuleLocalDataSource = PoseRuleLocalDataSource()) {
        self.dataSource = dataSource
    }

    /// - Parameters:
    ///   - menuID: 録画中メニューのID。
    ///   - legacyFallbackMenuID: `menuID` が `nil` の場合にのみ用いるフォールバック先メニューID。
    ///     `-UseLegacyUI` のようにメニュー選択導線を経由しない画面向け。`menuID` が非nilの場合は無視される
    ///     （＝ルール未整備メニューが誤ってフォールバック先の評価を受けることはない）。
    func resolve(menuID: String?, legacyFallbackMenuID: String? = nil) -> ExerciseRule? {
        guard let effectiveMenuID = menuID ?? legacyFallbackMenuID else {
            return nil
        }

        do {
            return try dataSource.loadRule(exerciseID: effectiveMenuID)
        } catch PoseRuleLocalDataSourceError.resourceNotFound {
            return nil
        } catch {
            print("Pose rule load failed for menuID=\(effectiveMenuID): \(error)")
            return nil
        }
    }
}

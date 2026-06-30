// 目的: Bundle内の姿勢評価ルールJSONを読み込む。
// 入出力: exerciseIDに対応する `ExerciseRule`。
// 依存: Foundation, Bundleリソース。
// 副作用: ファイル読み込み。

import Foundation

// --- Pose Rule Loading ---

/// ローカル同梱JSONから姿勢評価ルールを読み込む。
final class PoseRuleLocalDataSource {
    private let bundle: Bundle
    private let rulesSubdirectory = "rules"

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    /// 指定した運動IDに対応する姿勢評価ルールを読み込む。
    /// - Parameter exerciseID: 読み込み対象の運動ID。
    /// - Returns: decode済みの姿勢評価ルール。
    /// - Throws: リソース未検出、またはJSON decode失敗。
    func loadRule(exerciseID: String) throws -> ExerciseRule {
        let resourceName = resourceName(for: exerciseID)
        guard let url = bundle.url(forResource: resourceName,
                                   withExtension: "json",
                                   subdirectory: rulesSubdirectory) else {
            throw PoseRuleLocalDataSourceError.resourceNotFound(resourceName)
        }

        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(ExerciseRule.self, from: data)
        } catch let error as DecodingError {
            throw PoseRuleLocalDataSourceError.decodingFailed(error.localizedDescription)
        } catch {
            throw PoseRuleLocalDataSourceError.loadingFailed(error.localizedDescription)
        }
    }

    private func resourceName(for exerciseID: String) -> String {
        switch exerciseID {
        case "squat", "squat_basic":
            return "squat_rule"
        default:
            return "\(exerciseID)_rule"
        }
    }
}

// MARK: - Error

enum PoseRuleLocalDataSourceError: Error, LocalizedError {
    case resourceNotFound(String)
    case decodingFailed(String)
    case loadingFailed(String)

    var errorDescription: String? {
        switch self {
        case .resourceNotFound(let resource):
            return "Resource not found: \(resource)"
        case .decodingFailed(let reason):
            return "Failed to decode pose rule: \(reason)"
        case .loadingFailed(let reason):
            return "Failed to load pose rule: \(reason)"
        }
    }
}

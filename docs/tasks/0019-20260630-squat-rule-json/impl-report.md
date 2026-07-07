# IMPL-0019: スクワットJSONルール判定

- **Date**: 2026-06-30
- **Owner**: @tujing
- **Related PLAN**: `docs/tasks/0019-20260630-squat-rule-json/plan.md`
- **PRs**: 未作成
- **Status**: Done

## 1. 実装サマリ（What Changed）

- `Resources/rules/squat_rule.json` を追加し、`rules` フォルダ参照として Copy Bundle Resources に登録した。
- `PoseRule.swift` にスクワットルールJSONを decode する `Codable` モデルを追加した。
- `PoseRuleLocalDataSource.swift` に `Bundle.main.url(forResource:withExtension:subdirectory:)` を使った読み込み処理を追加した。
- `PoseRuleEvaluator.swift` に `knee_angle` / `hip_angle` のフェーズ照合、品質ルールのフィードバック、スコア倍率計算を追加した。
- `ScaledPoseHelper.swift` の既存スコア計算後に、膝角度・股関節角度を算出して JSON ルール評価を反映する処理を追加した。

## 2. 仕様の確定内容（Finalized Specs）

- Resource: `Resources/rules/squat_rule.json` は Bundle 内で `rules/squat_rule.json` として参照する。
- DataSource: `PoseRuleLocalDataSource.loadRule(exerciseID:)` は `squat` / `squat_basic` を `squat_rule.json` に解決する。
- Evaluation: フェーズ条件は `knee_angle` / `hip_angle`、品質ルールは `knee_angle_at_bottom` / `hip_angle_at_bottom` を照合する。
- Pose: 必要な関節が不足するフレームではルール評価をスキップし、既存スコアを維持する。

## 3. 計画との差分（Deviation from Plan）

- `squat_rule.json` は単体ファイル参照ではなく、Bundle 内サブディレクトリ参照を成立させるため `Resources/rules` フォルダ参照として Xcode project に登録した。
- UI 表示は非目標のため追加していない。フィードバックメッセージは現時点ではログ出力のみ。

## 4. テスト結果（Evidence）

- `ruby -rjson -e 'JSON.parse(File.read("Resources/rules/squat_rule.json")); puts "JSON OK"'`: 成功
- `plutil -lint PoseFinder.xcodeproj/project.pbxproj`: 成功
- `xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -destination-timeout 5 -derivedDataPath /tmp/PoseFinderDerivedData build`: 成功
- `PoseFinder.app/rules/squat_rule.json` の存在確認と JSON parse: 成功

## 5. 運用ノート（Operational Notes）

- 追加の環境変数、Secrets、サーバー設定は不要。
- ルール読み込みに失敗した場合、`ScaledPoseHelper` は既存スコアのみで継続する。
- Copy Bundle Resources は `rules` フォルダ参照のため、今後 `Resources/rules/*.json` を追加すると同フォルダ内に同梱される。

## 6. 既知の課題 / 次の改善（Known Issues / Follow-ups）

- レップカウントの状態管理は未実装。
- フィードバックメッセージの UI 表示は未実装。
- 現在はスクワットルールを常時評価するため、メニューIDに応じた評価ルール切り替えは今後の改善対象。

## 7. 関連ドキュメント（Links）

- `docs/tasks/0019-20260630-squat-rule-json/plan.md`
- `docs/tasks/0019-20260630-squat-rule-json/tasks.md`
- `docs/specs/tech.md`
- `docs/specs/structure.md`

## 8. 追記/正誤

- **バグ**: `ScaledPoseHelper.squatRuleMetrics()` が `kneeAngleAtBottom` / `hipAngleAtBottom` に毎フレームの現在角度をそのまま渡し、かつ `PoseRuleEvaluator.metricValue()` が `knee_angle_at_bottom` / `hip_angle_at_bottom` 未供給時に現在角度へフォールバックしていたため、直立時（膝角度 ≈170°）でも品質ルール `too_shallow`（`knee_angle_at_bottom > 100`）が常時発火し、正しい姿勢でもスコアが減点されていた。
- **修正**: `squatRuleMetrics()` から `kneeAngleAtBottom` / `hipAngleAtBottom` の引き渡しを削除（`nil` のまま）。`metricValue()` のフォールバック（`?? metrics.kneeAngle` / `?? metrics.hipAngle`）を削除し、bottom系メトリクス未供給時は品質ルールを発火させないようにした。レップの最下点角度を記録する状態管理は未実装のため、bottom系品質ルールは次タスク（レップカウント状態機械）実装まで機能しない。
- 回帰テスト `PoseFinderTests/PoseRuleEvaluatorTests.swift` を追加。

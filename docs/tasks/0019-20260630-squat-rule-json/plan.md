# PLAN-0019: スクワットJSONルール判定

- **Date**: 2026-06-30
- **Owner**: @tujing
- **Scope**: iOS / Docs
- **Status**: Draft

## 1. 背景 / 目的（Context & Goals）

- スクワット判定ルールを JSON としてアプリに同梱し、Swift 側で読み込めるようにする。
- 既存の教師Pose/生徒Poseの比較スコアに加えて、膝角度と股関節角度を JSON ルールに照合する評価処理を追加する。
- フェーズ判定、OK/NG、フィードバックメッセージを返す境界を用意し、今後のメニュー別ルール追加に備える。

## 2. 非目標（Non-Goals）

- UI の新規表示追加。
- レップカウントの完全実装。
- 既存の体格補正、動画同期、セッション保存仕様の変更。
- スクワット以外の運動ルール追加。

## 3. 影響範囲（Impact）

- Resource: `Resources/rules/squat_rule.json` を追加し、Copy Bundle Resources に登録する。
- Model: JSON ルールを `Codable` で表現する。
- DataSource: Bundle からルール JSON を読み込む。
- Evaluation: `knee_angle` / `hip_angle` をフェーズ条件・品質ルールに照合する。
- Pose: `ScaledPoseHelper` のスコア計算後にルール評価を呼び出す。
- DB/API/UI: 変更なし。

## 4. 代替案とトレードオフ（Alternatives & Trade-offs）

- 既存 `ScaledPoseHelper` にルール構造を直接実装する。
  - 利点: 実装箇所が少ない。
  - 欠点: 巨大化している既存クラスの責務がさらに増えるため却下。
- メニュー JSON にルールを埋め込む。
  - 利点: メニューとルールの対応が単一ファイルになる。
  - 欠点: 評価ルールの更新頻度・構造がメニュー表示情報と異なるため却下。
- `Resources/rules/*.json` と専用 DataSource/Evaluator を追加する。
  - 利点: 今後の運動別ルール追加に拡張しやすく、既存構成とも整合する。
  - 欠点: ファイル数は増える。
  - 選定理由: 既存の `Resources/training-menus.json` と `App/DataSources` 方針に合うため。

## 5. 実装方針（Design Overview）

- `Resources/rules/squat_rule.json` を Bundle に同梱する。
- `ExerciseRule` と関連モデルで JSON を decode する。
- `PoseRuleLocalDataSource` が `Bundle.main.url(forResource:withExtension:subdirectory:)` で `rules/squat_rule.json` を読み込む。
- `PoseRuleEvaluator` が角度指標を受け取り、フェーズ条件と品質ルールを評価する。
- `ScaledPoseHelper` は膝・股関節角度を `Pose` から算出し、評価結果を既存の `studentPose.score` に軽く反映する。

## 6. 実装手順（Implementation Steps）

1. `Resources/rules/squat_rule.json` を追加する。
2. `PoseFinder/App/Models/PoseRule.swift` に `Codable` モデルを追加する。
3. `PoseFinder/App/DataSources/PoseRuleLocalDataSource.swift` に Bundle 読み込みを追加する。
4. `PoseFinder/App/Services/PoseRuleEvaluator.swift` に角度照合を追加する。
5. `PoseFinder/Pose/ScaledPoseHelper.swift` のスコア計算部分から評価処理を呼び出す。
6. `PoseFinder.xcodeproj/project.pbxproj` に新規リソースと Swift ファイルを登録する。

## 7. テスト計画 / 受入基準（Test Plan / Acceptance Criteria）

- JSON parse が成功する。
- `xcodebuild` で `PoseFinder` がビルドできる。
- `squat_rule.json` がビルド成果物に含まれる。
- 既存の Pose スコア計算が失敗せず、ルール読み込み失敗時も従来スコアへフォールバックする。

## 8. ロールバック / リスク / 監視（Rollback, Risks, Monitoring）

- ロールバック: 追加ファイルと `ScaledPoseHelper` の呼び出しを戻す。
- リスク: 角度計算に必要な関節が欠落したフレームでは評価できない。
  - 軽減: 評価不能時は既存スコアを維持する。
- リスク: JSON 構造変更で decode に失敗する。
  - 軽減: DataSource はエラーを投げ、呼び出し側はフォールバックする。

## 9. 生成/更新すべきドキュメント（Artifacts to Produce）

- `docs/tasks/0019-20260630-squat-rule-json/tasks.md`
- 実装完了後に `docs/tasks/0019-20260630-squat-rule-json/impl-report.md`
- 必要に応じて `docs/specs/tech.md` / `docs/specs/structure.md`

## 10. 参照（References）

- `docs/specs/tech.md`
- `docs/specs/structure.md`
- `Resources/training-menus.json`

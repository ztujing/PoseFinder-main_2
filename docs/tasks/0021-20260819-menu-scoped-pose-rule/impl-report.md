# IMPL-0021: メニュー別姿勢評価ルール適用

- **Date**: 2026-08-19
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0021](plan.md)
- **PRs**: 未作成
- **Status**: Partially Done

## 1. 実装サマリ（What Changed）

- `ScaledPoseHelper` から静的な `squatRule` 固定読み込みを削除し、`init` に `exerciseRule: ExerciseRule?` を必須引数として追加した。`applySquatRuleScoreIfNeeded` は `applyRuleScoreIfNeeded(baseScore:)` にリネームし、`exerciseRule` が `nil` なら既存スコアをそのまま返す。
- `PoseFinder/App/Services/PoseRuleResolver.swift` を新設し、`menuID` からルールを解決するロジックを `ViewController` から切り出した（`resourceNotFound` は無評価、`decodingFailed`/`loadingFailed` は警告ログを出したうえで無評価）。
- `ViewController` に `recordingPoseRule` / `usesLegacyDefaultPoseRule` を追加し、`resolvePoseRuleForCurrentMenu()` で `recordingMenuID` 確定後に1回だけルールを解決、`ScaledPoseHelper` 呼び出し2箇所に渡すようにした。
- `-UseLegacyUI` は `usesLegacyDefaultPoseRule = true` を設定し、`PoseRuleResolver` の `legacyFallbackMenuID` 経由でスクワット向けルールを既定値にした（`recordingMenuID` 自体は変更せず、先生動画解決・体格補正キャッシュの既存挙動は変えていない）。
- `docs/specs/structure.md` / `docs/specs/tech.md` をメニュー別ルール解決の設計に合わせて更新した。
- テスト追加: `ScaledPoseHelperTests.swift`、`PoseRuleLocalDataSourceTests.swift`、`PoseRuleResolverTests.swift`。

## 2. 仕様の確定内容（Finalized Specs）

- `docs/specs/structure.md`: 姿勢評価ルールは `ViewController` が録画メニュー確定時に1回だけ解決し、`ScaledPoseHelper` へ渡す。`squat` のみ `squat_rule.json` が対応、`plank`/`pushup` は無評価。
- `docs/specs/tech.md`: ルール未整備メニューやJSON破損時は既存スコアを維持すること、本修正が新規録画のスコア計算にのみ影響することを追記。

## 3. 計画との差分（Deviation from Plan）

- 初期実装は `-UseLegacyUI` 対応として `recordingMenuID = "squat"` を直接設定していたが、Codexレビューで「先生動画解決・体格補正キャッシュ等の既存挙動まで変えてしまう」と指摘を受け、`usesLegacyDefaultPoseRule` フラグと `PoseRuleResolver.resolve(menuID:legacyFallbackMenuID:)` による分離設計に変更した。
- 同レビューを受け、ルール解決ロジックをStoryboard非依存で単体テストできるよう `PoseRuleResolver` として切り出した（当初計画にはなかった追加ファイル）。

## 4. テスト結果（Evidence）

- `xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -destination-timeout 5 build`: 成功
- `plutil -lint PoseFinder.xcodeproj/project.pbxproj`: 成功
- `xcodebuild test`（ユーザーがXcode上で実行）: `PoseFinderTests` 10件中、`ScaledPoseHelperTests` / `PoseRuleLocalDataSourceTests` / `PoseRuleResolverTests`（legacyフォールバック対応前の版） / 既存 `PoseRuleEvaluatorTests` は成功。`poseReplayLoadBenchmark_recordsMedianForThreeRuns` のみ失敗したが、0010由来のタイミング依存ベンチマークで本タスクと無関係の既知の低速テスト（0020 impl-report §4に同様の記録あり）。
- CLIからの `xcodebuild test` は、ローカル環境の `DVTDeviceOperation` エラー（本タスクと無関係な環境要因）によりシミュレータを検出できず未実施。

受入基準（DoD）の充足状況:

- [x] `xcodebuild build` 成功
- [x] 既存ユニットテスト（TrainingMenu系・PoseRuleEvaluator系）がグリーン
- [ ] `PoseRuleResolverTests` 追加2件（legacyフォールバック関連）のXcode上での実行確認
- [ ] squat / plank / pushup 録画でルール評価が意図どおり効く/効かないことの実機・シミュレータ確認
- [ ] `-UseLegacyUI` 起動でもスクワット評価が従来どおり効くことの確認

## 5. 運用ノート（Operational Notes）

- 本修正は新規録画の `pose.ndjson` のスコア計算にのみ影響し、既存保存済みセッションのスコアは再計算されない。
- ロールバックする場合は `ScaledPoseHelper.swift` / `ViewController.swift` / `PoseFinderApp.swift` / `PoseRuleResolver.swift` の変更と `project.pbxproj` の登録を取り消せば旧挙動（squat固定ルール）に戻る。スキーマ変更はない。

## 6. 既知の課題 / 次の改善（Known Issues / Follow-ups）

- `plank_rule.json` / `pushup_rule.json` の新規作成は引き続き未着手（0019/0020からの既知課題を継続）。
- 実機/シミュレータでのDoD項目（§4参照）は未実施。
- 撮影画面で先生の基準ポーズと生徒の検出ポーズを重ねて描画する既存仕様（`PoseImageView.show`）について、動作確認中に「棒人間が二重に見える」との指摘があったが、本タスクの変更とは無関係な既存仕様であることを確認済み。

## 7. 関連ドキュメント（Links）

- `docs/tasks/0021-20260819-menu-scoped-pose-rule/plan.md`
- `docs/tasks/0021-20260819-menu-scoped-pose-rule/tasks.md`
- `docs/tasks/0019-20260630-squat-rule-json/`
- `docs/tasks/0020-20260708-video-angle-pushup-menu/`

## 8. 追記/正誤

- なし

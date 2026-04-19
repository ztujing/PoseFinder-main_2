# IMPL-0015: MVP完了検証と安定化

- **Date**: 2026-04-19
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0015](docs/tasks/0015-20260419-mvp-completion/plan.md)
- **PRs**: 
- **Status**: Done

## 1. 実装サマリ（What Changed）

- 0015 の計画を `Approved` に更新し、タスクを `In Progress` として進行開始した。
- `testPoseSyncPlayback` が旧仕様の `session.detail.posePreview` を期待して失敗していたため、現行仕様の動画再生中 Pose 同期オーバーレイ `session.detail.syncedPoseOverlay` を確認するテストへ更新した。
- `testRecordingCompletionNavigation` / `testPoseSyncPlayback` の 2 件をまとめて再実行し、成功を確認した。
- 実機で `Home → TrainingMenuDetail → Recording → SessionDetail` の実録画導線に問題がないことを確認した。

## 2. 仕様の確定内容（Finalized Specs）

- `docs/specs/ui.md` の更新なし。
- 既存仕様どおり、動画があるセッション詳細では静的 Pose プレビューではなく、再生中の Pose 同期オーバーレイを表示する。
- 静的 Pose プレビューは動画欠損時の代替表示に限定される。

## 3. 計画との差分（Deviation from Plan）

- UI テストの安定化として、`accessibilityIdentifier` の追加ではなく、テスト側の期待 identifier を現行 UI 仕様へ合わせた。
- UI テストは `-UITestSeedSession` / `-UITestAutoCompleteRecording` を使ったシードデータ検証であり、実録画導線は実機手動確認で補完した。

## 4. テスト結果（Evidence）

- 初回 UI テスト実行:
  - コマンド: `xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -derivedDataPath /tmp/PoseFinderDerivedData-0015-uitest test -only-testing:PoseFinderUITests/PoseFinderUITests/testRecordingCompletionNavigation -only-testing:PoseFinderUITests/PoseFinderUITests/testPoseSyncPlayback`
  - 日時: 2026-04-19 20:49 JST
  - 結果: `testRecordingCompletionNavigation` は成功、`testPoseSyncPlayback` は `session.detail.posePreview` 未検出で失敗（`** TEST FAILED **`）。
  - xcresult: `/tmp/PoseFinderDerivedData-0015-uitest/Logs/Test/Test-PoseFinder-2026.04.19_20-49-17-+0900.xcresult`
- 修正後の切り分け実行:
  - コマンド: `xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -derivedDataPath /tmp/PoseFinderDerivedData-0015-uitest test -only-testing:PoseFinderUITests/PoseFinderUITests/testPoseSyncPlayback`
  - 日時: 2026-04-19 21:05 JST
  - 結果: `testPoseSyncPlayback` 成功（`** TEST SUCCEEDED **`）。
  - xcresult: `/tmp/PoseFinderDerivedData-0015-uitest/Logs/Test/Test-PoseFinder-2026.04.19_21-05-46-+0900.xcresult`
- 最終 UI テスト実行:
  - コマンド: `xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -derivedDataPath /tmp/PoseFinderDerivedData-0015-uitest-final test -only-testing:PoseFinderUITests/PoseFinderUITests/testRecordingCompletionNavigation -only-testing:PoseFinderUITests/PoseFinderUITests/testPoseSyncPlayback`
  - 日時: 2026-04-19 21:17 JST
  - 結果: `PoseFinderUITests` 2 件成功（`** TEST SUCCEEDED **`）。
  - xcresult: `/tmp/PoseFinderDerivedData-0015-uitest-final/Logs/Test/Test-PoseFinder-2026.04.19_21-17-09-+0900.xcresult`
- 実録画確認:
  - 環境: 実機（ユーザー確認）
  - 日時: 2026-04-19
  - 手順: `Home → TrainingMenuDetail → Recording → SessionDetail`
  - 結果: 問題なし。録画完了後の詳細遷移、履歴からの詳細表示、再生ボタンと Pose 同期オーバーレイの導線が成立することを確認。

## 5. 運用ノート（Operational Notes）

- サンドボックス内の通常実行では CoreSimulatorService への接続と `/Users/tujing/Library/Logs/CoreSimulator` へのログ書き込みが `Operation not permitted` で失敗したため、UI テストは権限昇格で実行した。
- `PoseFinderUITests` は `-UITestSeedSession` / `-UITestOpenSessionList` / `-UITestOpenTrainingDetail` / `-UITestAutoCompleteRecording` を利用しており、実カメラ録画の完全な代替ではない。0015 ではユーザーによる実機確認で補完済み。
- ビルド警告として、Pods の古い iOS Simulator deployment target、既存 Swift コードの `var` 未変更警告、Storyboard の deprecated SF Symbol 警告が出ている。0015 のテスト修正とは独立した既存警告である。

## 6. 既知の課題 / 次の改善（Known Issues / Follow-ups）

- `ScaledPoseHelper` など既存コードの warning 整理は後続タスク候補。

## 7. 関連ドキュメント（Links）

- `docs/tasks/0015-20260419-mvp-completion/plan.md`
- `docs/tasks/0015-20260419-mvp-completion/tasks.md`
- `docs/specs/ui.md`
- `PoseFinderUITests/PoseFinderUITests.swift`

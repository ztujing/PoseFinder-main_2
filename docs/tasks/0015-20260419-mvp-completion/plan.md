# PLAN-0015: MVP完了検証と安定化

- **Date**: 2026-04-19
- **Owner**: @tujing
- **Scope**: FE / Docs
- **Status**: Approved

## 1. 背景 / 目的（Context & Goals）

- 課題: 0009 で MVP 導線の UI テストは一度 Green 化済みだが、0014 までで撮影通知とセッション詳細の挙動が更新されたため、MVP 完了状態としての回帰検証と仕様整合を再確認する必要がある。
- 目的: `Home → TrainingMenuDetail → Recording → SessionDetail` のコア導線を再検証し、`SessionList` からの再生導線も含めて MVP として完了判断できる状態にする。
- 目的: 既存 `docs/specs/ui.md` と現行コードの整合を確認・更新し、MVP 仕様の正本を確定する。

## 2. 非目標（Non-Goals）

- 新機能追加（通知 ON/OFF、音声ガイド、スプラッシュ画面、設定画面など）。
- クラウド同期や DB 導入。
- 長尺/high-fps セッションの大規模最適化。

## 3. 影響範囲（Impact）

- UI: ホーム、トレーニングメニュー詳細、撮影、セッション一覧、セッション詳細のコア導線。
- Docs: `docs/specs/ui.md` の MVP 仕様と `docs/tasks/0015-20260419-mvp-completion/*` のタスク記録。
- テスト: 既存 `PoseFinderUITests` の安定化と実行確認。

## 4. 代替案とトレードオフ（Alternatives & Trade-offs）

- 代替案A: 現状のまま次機能へ進む。
  - 利点: 早く次に進める。
  - 欠点: MVP 完了の品質保証が不十分で、回帰リスクが残る。
  - 却下理由: 既存タスクの目的は MVP 安定化であり、現状ではそこを優先すべき。
- 代替案B: `通知 ON/OFF 設定` などのオプションを 0015 に組み込む。
  - 利点: 使いやすさの改善。
  - 欠点: MVP 完了の本質から逸れる。
  - 却下理由: 今回の優先目標は基本機能の完了と検証である。
- 選定理由: MVP の完成度と品質検証を最優先とし、オプションは後続タスクに回す。

## 5. 実装方針（Design Overview）

- まずは現行のコア導線を手動および自動テストで確認する。
- UI テストは `-UITestAutoCompleteRecording` / `-UITestSeedSession` によるシードデータ検証であり、実カメラ録画の完全な代替ではないため、実機またはシミュレータでの手動確認結果も証跡として残す。
- `docs/specs/ui.md` が現状の実装と齟齬している場合は、まずは最小の修正を行って仕様を現状に合わせる。
- `PoseFinderUITests` の実行結果を基に、必要であれば `accessibilityIdentifier` 付与や起動引数の安定化を行う。これは新機能ではなく、テスト安定化のための改善である。

## 6. 実装手順（Implementation Steps）

1. コア導線の確認
   - `HomeView` から `TrainingMenuDetailView` へ遷移
   - `TrainingMenuDetailView` から `RecordingSessionScreen` を起動
   - 録画完了後に `SessionDetailView` へ自動遷移することを確認
   - `SessionListView` から `SessionDetailView` へ遷移できることを確認
2. UI テストの実行と安定化
   - 既存 `PoseFinderUITests` を実行し、失敗の原因を特定する
   - `testRecordingCompletionNavigation` / `testPoseSyncPlayback` の実行コマンドと結果を記録する
   - 必要なら `accessibilityIdentifier` 追加やシードセッション起動引数の改善を行う
3. 仕様整合の確認
   - `docs/specs/ui.md` の記載内容と現行画面の差分を洗い出す
   - 差分があれば最小限で `docs/specs/ui.md` を更新する
4. ドキュメントの更新
   - `docs/tasks/0015-20260419-mvp-completion/tasks.md` を進捗管理に使用する
   - 実装完了後に `docs/tasks/0015-20260419-mvp-completion/impl-report.md` を作成する

## 7. テスト計画 / 受入基準（Test Plan / Acceptance Criteria）

- `PoseFinderUITests` が実行可能で、`testRecordingCompletionNavigation` と `testPoseSyncPlayback` が成功する。
- 自動テストの実行コマンド、実行日時、結果、失敗時のログまたは `xcresult` パスを `impl-report.md` に記録する。
- Core flow が手動でも通る:
  - メニュー選択 → 撮影開始 → 録画完了 → セッション詳細表示
  - セッション一覧から詳細再生
  - 実機またはシミュレータで、実録画を伴う確認結果を `impl-report.md` に記録する
- `docs/specs/ui.md` が現行 UI と整合している。
- 新機能追加は行わず、既存機能の完了と安定化に限定する。

## 8. ロールバック / リスク / 監視（Rollback, Risks, Monitoring）

- 失敗時: 変更を最小にし、差分を元に戻して従来の動作に復帰する。
- リスク: UI テスト安定化のための変更が機能を変えてしまう可能性。
- 軽減策: 変更はまず手動確認で検証し、テスト実行前に `accessibilityIdentifier` のみを追加する。

## 9. 生成/更新すべきドキュメント（Artifacts to Produce）

- `docs/tasks/0015-20260419-mvp-completion/tasks.md`
- `docs/tasks/0015-20260419-mvp-completion/impl-report.md`
- `docs/specs/ui.md`（必要に応じて更新）

## 10. 参照（References）

- `docs/tasks/0009-20260306-mvp-completion/plan.md`
- `docs/tasks/0009-20260306-mvp-completion/impl-report.md`
- `PoseFinderUITests/PoseFinderUITests.swift`
- `PoseFinder/App/Views/TrainingMenuDetailView.swift`
- `PoseFinder/App/Views/SessionDetailView.swift`
- `PoseFinder/App/Views/RecordingSessionContainerView.swift`

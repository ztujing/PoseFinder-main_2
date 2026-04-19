# TASKS-0015: MVP完了検証と安定化

- **Date**: 2026-04-19
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0015](docs/tasks/0015-20260419-mvp-completion/plan.md)
- **Scope**: FE / Docs
- **Status**: In Progress

> 本ファイルは `plan.md` の「実装手順（Implementation Steps）」を
> 実際の作業単位に分解した **2階層のチェックリスト** です。
> AIコーディングや日々の実装は、この順序に沿って進めます。

## 1. 準備 / セットアップ

- [x] ブランチを作成する
  - [x] `feature/0015-mvp-completion` を作成
  - [x] 最新 `main` をフェッチしてリベース/マージする
- [x] 環境を確認する
  - [x] `xcodebuild` が動作することを確認
  - [x] シミュレータまたは実機の起動状態を確認

## 2. 実装タスク（Implementation Tasks）

- [x] コア導線の確認
  - [x] `HomeView` から `TrainingMenuDetailView` へ遷移できる
  - [x] `TrainingMenuDetailView` の「撮影を開始」から `RecordingSessionScreen` が開く
  - [x] 録画完了後に `SessionDetailView` へ自動遷移する
  - [x] `SessionListView` から `SessionDetailView` へ遷移できる
- [x] UI テストの実行と安定化
  - [x] `PoseFinderUITests` を実行する
  - [x] `testRecordingCompletionNavigation` が通ることを確認する
  - [x] `testPoseSyncPlayback` が通ることを確認する
  - [x] 実行コマンド、実行日時、結果、`xcresult` パスを記録する
  - [x] 不安定な要素があれば `accessibilityIdentifier` を追加・修正する
- [x] 仕様整合の確認
  - [x] `docs/specs/ui.md` を現状の画面フローに照らして確認する
  - [x] 不一致があれば最小限の修正で更新する

## 3. テスト / 品質確認

- [x] 手動確認
  - [x] Home → TrainingMenuDetail → Recording → SessionDetail の流れが通る
  - [x] SessionList から任意セッションを開ける
  - [x] SessionDetail で再生ボタンと Pose 同期オーバーレイが動作する
  - [x] 実録画を伴う確認結果を `impl-report.md` に記録する
- [x] 自動テスト
  - [x] `PoseFinderUITests` の実行
  - [x] `xcodebuild` で `testRecordingCompletionNavigation` / `testPoseSyncPlayback` を絞り込んで実行

## 4. ドキュメント / レビュー準備

- [x] `docs/tasks/0015-20260419-mvp-completion/impl-report.md` に実装結果と検証証跡を記入する
- [x] `docs/specs/ui.md` の更新有無と判断理由を反映する
- [x] 変更内容の要約を PR またはレビューコメント用に整理する

## 5. マージ / アフターケア

- [ ] PR を作成し、`PLAN-0015` / `TASKS-0015` / `impl-report` をリンクする
- [ ] マージ後に `impl-report.md` を `Done` に更新する
- [ ] 残課題があればフォローアップ Issue を作成する

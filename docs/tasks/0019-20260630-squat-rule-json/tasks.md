# TASKS-0019: スクワットJSONルール判定

- **Date**: 2026-06-30
- **Owner**: @tujing
- **Related PLAN**: `docs/tasks/0019-20260630-squat-rule-json/plan.md`
- **Scope**: iOS / Docs
- **Status**: In Progress

> 本ファイルは `plan.md` の「実装手順（Implementation Steps）」を実作業単位へ分解した2階層のチェックリストです。

## 1. 準備 / セットアップ

- [x] リポジトリ / ブランチの準備
  - [x] `feature/0019-squat-rule-json` ブランチ作成
  - [x] 既存の Resources / DataSources / Pose 構成を確認

## 2. 実装タスク（Implementation Tasks）

- [x] ルールJSONをBundleへ追加
  - [x] `Resources/rules/squat_rule.json` を作成
  - [x] JSON parse を確認
  - [x] Xcode の Copy Bundle Resources に登録

- [x] Swiftモデルと読み込み処理を追加
  - [x] `PoseFinder/App/Models/PoseRule.swift` を作成
  - [x] `PoseFinder/App/DataSources/PoseRuleLocalDataSource.swift` を作成
  - [x] 新規 Swift ファイルを Xcode project に登録

- [x] JSONルール評価処理を追加
  - [x] `PoseFinder/App/Services/PoseRuleEvaluator.swift` を作成
  - [x] `knee_angle` / `hip_angle` の条件照合を実装
  - [x] 品質ルールのフィードバックメッセージを返す

- [x] 既存姿勢判定へ接続
  - [x] `ScaledPoseHelper.swift` で膝角度・股関節角度を算出
  - [x] `PoseRuleEvaluator` を呼び出す
  - [x] 評価不能時は既存スコアを維持する

## 3. テスト / 品質確認

- [x] JSON / project 構文確認
  - [x] `squat_rule.json` の JSON parse 成功
  - [x] `PoseFinder.xcodeproj/project.pbxproj` の構文確認
- [x] ビルド確認
  - [x] `xcodebuild` で `PoseFinder` のビルド成功を確認
  - [x] ビルド成果物に `squat_rule.json` が含まれることを確認

## 4. ドキュメント / レビュー準備

- [x] `impl-report.md` のドラフト作成
  - [x] What changed / Evidence / Follow-ups を記載
- [x] `docs/specs/*` の更新要否を確認
  - [x] 仕様差分がある場合は該当 specs を更新

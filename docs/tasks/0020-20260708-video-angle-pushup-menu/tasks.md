# TASKS-0020: お手本動画の横アングル化とプッシュアップメニュー追加

- **Date**: 2026-07-08
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0020](plan.md)
- **Scope**: FE | Docs
- **Status**: In Progress

> 本ファイルは `plan.md` の「実装手順（Implementation Steps）」を
> 実際の作業単位に分解した **2階層のチェックリスト** です。
> 着手条件: 0019のテストpbxproj登録＋push、および 0018（0017内包）のmainマージが完了していること。

## 0. 事前決定（plan.md「承認前に決めること」）

- [x] プッシュアップ採用テイクの決定（0901 / 0300 / 0461）→ ~~0901（30秒版）~~ **訂正(2026-07-14): 0901は横アングルのプランクと判明。プッシュアップは0461を採用**
- [x] スクワット横動画のトリミング要否の決定 → **トリミングなし**
- [x] plan.md を Approved に更新（2026-07-11）

## 1. 準備 / セットアップ

- [x] 先行作業の完了確認
  - [x] `PoseRuleEvaluatorTests.swift` が pbxproj に登録され `xcodebuild test` で実行されている
  - [x] main が origin/main へ push 済み
  - [x] 0018（0017内包）が main へマージ済み
- [x] `feature/0020-video-angle-pushup-menu` ブランチ作成

## 2. 実装タスク（Implementation Tasks）

- [x] 大タスク1: 動画素材の確定と配置
  - [x] トリミング・再エンコード → 不要（決定: 両動画ともそのまま使用）
  - [x] `Resources/videos/squat.mp4` を横アングル版（`~/Desktop/pose_extraction/0001-0571.mp4`）で置き換え
  - [x] `Resources/videos/pushup.mp4` を追加（`~/Desktop/0001-0461.mp4`。当初 `0001-0901.mp4` としたのは誤りで `plank.mp4` へ差し替え）
- [x] 大タスク2: メニュー定義の更新
  - [x] `Resources/training-menus.json`: squat に `teacherVersion: 2` を追加
  - [x] `Resources/training-menus.json`: pushup エントリ追加（id: `pushup`、文案は draft.md §6 流用、`videoFileName: "pushup.mp4"`）
- [x] 大タスク3: Xcode プロジェクト登録
  - [x] `pushup.mp4` の PBXFileReference / PBXBuildFile / group / Resources phase 追加（既存 squat.mp4 と同形式）
  - [x] `plutil -lint PoseFinder.xcodeproj/project.pbxproj` で構文確認

## 3. テスト / 品質確認

- [x] `xcodebuild build` 成功、ビルド成果物に `pushup.mp4`・新 `squat.mp4` を確認
- [x] `xcodebuild test` で既存ユニットテストがグリーン（`TrainingMenuLocalDataSourceTests` をメニュー3件前提に更新済み）
- [x] 手動確認
  - [x] ホームに3メニュー表示、プッシュアップ詳細でお手本動画再生（squat/plank/pushupの動画内容も正しいことを確認）
  - [x] スクワット録画で新動画から教師Pose検出・棒人間オーバーレイ表示（横アングルでの検出品質を確認 → **Go判断**）
  - [x] ~~teacherVersion 更新によるキャリブレーション再実行の確認~~ → UI非表示のため確認手段がなく今回スキップ（impl-report.md参照）
  - [x] 旧セッションのセッション詳細表示に影響がないこと

## 4. ドキュメント / レビュー準備

- [x] `impl-report.md` のドラフト作成
- [x] `docs/specs/product.md` / `docs/specs/ui.md` 更新（メニュー3件化）→ product.mdはメニュー数への言及なしのため変更不要と判断、ui.mdのみ更新
- [x] `docs/tasks/draft.md` へ採用結果を追記
- [ ] `docs/release-notes.md` 更新 → 実機Go/No-Go判断後に追記

## 5. マージ / アフターケア

- [ ] main へマージ・push
- [ ] `impl-report.md` を `Done` に更新
- [ ] フォローアップの整理（正面動画の複数アングル対応、pushup_rule.json、メニューID連動ルール切替、レップカウント状態管理）

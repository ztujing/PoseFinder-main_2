# TASKS-0016: UX評価用トレーニング素材整備

- **Date**: 2026-05-19
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0016](docs/tasks/0016-20260519-training-materials/plan.md)
- **Scope**: FE | Docs
- **Status**: Done

> 本ファイルは `plan.md` の「実装手順（Implementation Steps）」を  
> 実際の作業単位に分解した **2階層のチェックリスト** です。  
> AI コーディングや日々の実装は、この順序に沿って進めます。

## 1. 準備 / セットアップ

- [x] リポジトリ / ブランチの準備
  - [x] `feature/0016-training-materials` ブランチ作成
  - [x] 用意済み動画の配置確認

## 2. 実装タスク（Implementation Tasks）

- [x] メニュー定義の2メニュー化
  - [x] `Resources/training-menus.json` をスクワット基礎・プランク基礎に更新
  - [x] `videoFileName` を `squat.mp4` / `plank.mp4` に更新
  - [x] `TrainingMenu.sampleData` を JSON と同期

- [x] 動画リソース登録
  - [x] `Resources/videos/squat.mp4` / `Resources/videos/plank.mp4` の存在確認
  - [x] `PoseFinder.xcodeproj/project.pbxproj` に動画ファイル参照を追加
  - [x] Copy Bundle Resources に2本の動画を追加

- [x] Documents 側素材更新対応
  - [x] `training-menus.json` のコピーを同名ファイル置き換えに変更
  - [x] `.mp4` のコピーを同名ファイル置き換えに変更
  - [x] 別名旧動画は参照されない前提を docs に記載

- [x] セッション詳細のお手本動画対応
  - [x] 録画開始時にメニューID・教師バージョン・お手本動画ファイル名を渡す
  - [x] `session.json` に録画元メニュー情報を任意項目として保存する
  - [x] 録画画面の先生動画を固定 `traning.mp4` から対象メニュー動画へ変更する
  - [x] 先生動画から検出したPoseを教師Poseオーバーレイに使う
  - [x] `SessionDetailView` で対象メニューのお手本動画を表示する
  - [x] 既存の録画動画 + Pose 同期表示を「録画動画」として維持する

- [x] テスト更新
  - [x] `TrainingMenuLocalDataSourceTests` の件数期待値を2件に更新
  - [x] `squat.mp4` / `plank.mp4` の参照確認を追加
  - [x] `RecordingSessionRepository` のメニュー情報読み込み確認を追加

## 3. テスト / 品質確認

- [x] 構文確認
  - [x] `Resources/training-menus.json` の JSON parse 確認
  - [x] `PoseFinder.xcodeproj/project.pbxproj` の構文確認

- [x] ビルド確認
  - [x] `xcodebuild` で `PoseFinder` のビルド成功を確認
  - [x] ビルド成果物に `training-menus.json`, `squat.mp4`, `plank.mp4` が含まれることを確認

- [x] 自動テスト
  - [x] `TrainingMenuLocalDataSourceTests` の成功確認

## 4. ドキュメント / レビュー準備

- [x] `impl-report.md` のドラフト作成
  - [x] 実装サマリを記載
  - [x] 検証コマンドと結果を記載

- [x] `docs/specs/*` の更新
  - [x] `docs/specs/ui.md` に暫定2メニュー構成を反映
  - [x] `docs/specs/structure.md` に置き換えコピー仕様を反映

- [x] `docs/tasks/draft.md` の整理
  - [x] 用意済み2動画構成を追記
  - [x] 0016 Plan 作成前の未決事項を更新

## 5. マージ / アフターケア

- [ ] PR 作成
  - [ ] Plan / Tasks / Specs を PR にリンク
  - [ ] ビルド・テスト結果を PR に記載

- [ ] 後続素材の整理
  - [ ] 追加動画が揃った段階で3〜4メニューへ拡張するか判断
  - [ ] `bg_blue.mp4` / `traning.mp4` の整理要否を判断

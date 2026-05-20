# PLAN-0016: UX評価用トレーニング素材整備

- **Date**: 2026-05-19
- **Owner**: @tujing
- **Scope**: FE | Docs
- **Status**: Approved

## 1. 背景 / 目的（Context & Goals）

- UX評価前に、実利用に近いトレーニングメニュー素材をアプリ内で確認できる状態にする。
- 用意済みのお手本動画はスクワットとプランクの2本であり、追加素材はまだ揃っていない。
- いったん2メニュー構成に絞り、メニュー一覧、詳細文言、チェックポイント、参考動画の対応を成立させる。

## 2. 非目標（Non-Goals）

- 3本目以降の動画素材追加は今回の対象外とする。
- トレーニングメニュー配信のリモート化は行わない。
- ホームや詳細画面の大幅なUI再設計は行わない。
- 既存の `bg_blue.mp4` / `traning.mp4` の整理・削除は今回の必須範囲に含めない。

## 3. 影響範囲（Impact）

- UI: ホームに表示されるトレーニングメニューが、暫定でスクワット基礎・プランク基礎の2件になる。
- UI: メニュー詳細の参考動画が `squat.mp4` / `plank.mp4` を参照する。
- UI: 録画画面のお手本動画と教師Poseオーバーレイが、選択メニューの動画を元に表示される。
- UI: セッション詳細で、録画元メニューに対応するお手本動画を表示する。
- リソース: `Resources/videos/` 配下の動画を Xcode の Copy Bundle Resources に登録する。
- ローカルデータ: 起動時に `training-menus.json` と同名動画を Documents 側へ置き換えコピーする。
- Docs: `docs/specs/ui.md` / `docs/specs/structure.md` を実装内容に合わせて更新する。

## 4. 代替案とトレードオフ（Alternatives & Trade-offs）

- 代替案A: 3〜4メニュー分の動画が揃うまで実装を待つ。
  - 利点: メニュー構成を後から変えずに済む。
  - 欠点: UX評価の開始が遅れる。
  - 却下理由: 現時点で2本は確認可能なため、先に評価導線を成立させる。
- 代替案B: 既存3メニューを維持し、不足動画は `bg_blue.mp4` のままにする。
  - 利点: メニュー数を変えずに済む。
  - 欠点: 実素材と仮素材が混在し、UX評価の観察結果がぶれる。
  - 却下理由: 実利用に近い素材だけを表示する方が評価しやすい。
- 選定理由: 用意済み素材に合わせて2メニューへ絞ることで、評価対象の品質を揃える。

## 5. 実装方針（Design Overview）

- `Resources/training-menus.json` をスクワット基礎・プランク基礎の2件に更新する。
- 各メニューの `videoFileName` は、実在する `squat.mp4` / `plank.mp4` に合わせる。
- 動画は `Resources/videos/` に配置し、Xcode の Copy Bundle Resources に登録する。
- `AppDelegate` の素材コピー処理は、既存 Documents 側の同名ファイルを置き換える。
- 録画セッションの `session.json` には、録画元メニューID、教師バージョン、お手本動画ファイル名を任意項目として保存する。
- 録画画面の先生動画再生と教師Pose検出は、固定の `traning.mp4` ではなく録画元メニューの `videoFileName` を使う。
- `SessionDetailView` は保存済みメタデータから対象メニューのお手本動画を解決し、録画動画とは別枠で表示する。
- テストはローカル JSON 読み込みの期待件数と動画ファイル名を更新する。

## 6. 実装手順（Implementation Steps）

1. `feature/0016-training-materials` ブランチを作成する。
2. `Resources/videos/` に `squat.mp4` / `plank.mp4` を配置する。
3. `Resources/training-menus.json` を2メニュー構成に更新する。
4. `PoseFinder/App/Models/TrainingMenu.swift` のサンプルデータを JSON と同期する。
5. `PoseFinder.xcodeproj/project.pbxproj` に2本の動画を Copy Bundle Resources として登録する。
6. `PoseFinder/App/AppDelegate.swift` の Documents コピー処理を同名ファイル置き換え対応にする。
7. `PoseFinderTests/TrainingMenuLocalDataSourceTests.swift` の期待値を2メニュー構成に合わせる。
8. セッション保存メタデータに、録画元メニューのお手本動画情報を保存する。
9. 録画画面で、対象メニューのお手本動画と教師Poseオーバーレイを表示する。
10. セッション詳細画面で、対象メニューのお手本動画を表示する。
11. `docs/specs/ui.md` / `docs/specs/structure.md` を更新する。
12. JSON / project 構文、ビルド、対象テストで検証する。

## 7. テスト計画 / 受入基準（Test Plan / Acceptance Criteria）

- JSON 構文検証で `Resources/training-menus.json` が parse できる。
- `PoseFinder.xcodeproj/project.pbxproj` が構文エラーにならない。
- `xcodebuild` で `PoseFinder` がビルド成功する。
- ビルド成果物に `training-menus.json`, `squat.mp4`, `plank.mp4` が含まれる。
- `TrainingMenuLocalDataSourceTests` が成功する。
- `RecordingSessionRepository` が `session.json` のお手本動画情報を読み取れる。
- 録画画面ではプランク選択時に `plank.mp4`、スクワット選択時に `squat.mp4` を先生動画として再生し、その動画から教師Poseを検出する。
- プランクのセッション詳細では `plank.mp4`、スクワットのセッション詳細では `squat.mp4` をお手本動画として解決する。
- 受入チェックリスト:
  - [x] ホーム表示対象が暫定2メニューに整理されている
  - [x] 各メニューが実在動画を参照している
  - [x] 動画が Copy Bundle Resources に登録されている
  - [x] Documents 側の同名旧素材が置き換えられる
  - [x] 録画画面の先生動画と教師Poseが録画元メニューに対応している
  - [x] セッション詳細で録画元メニューのお手本動画を表示できる
  - [x] specs が実装内容と一致している

## 8. ロールバック / リスク / 監視（Rollback, Risks, Monitoring）

- ロールバックは `Resources/training-menus.json` と `TrainingMenu.swift` を既存3メニュー構成へ戻し、動画リソース登録を外す。
- 既存 Documents 側に別名の旧動画は残る可能性があるが、JSON から参照されなければ利用されない。
- 起動時に動画を置き換えコピーするため、動画サイズが増えた場合は起動直後のI/O負荷に注意する。
- `bg_blue.mp4` / `traning.mp4` は未整理のため、後続で不要リソース整理を検討する。

## 9. 生成/更新すべきドキュメント（Artifacts to Produce）

- `docs/tasks/0016-20260519-training-materials/tasks.md`
- `docs/tasks/0016-20260519-training-materials/impl-report.md`
- `docs/specs/ui.md`
- `docs/specs/structure.md`
- `docs/tasks/draft.md`

## 10. 参照（References）

- `docs/tasks/draft.md`
- `docs/tasks/0008-20260303-training-menu-config/plan.md`
- `docs/adr/0009-2026-03-03-training-menu-datasource-abstraction.md`

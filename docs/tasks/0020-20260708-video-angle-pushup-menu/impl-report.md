# IMPL-0020: お手本動画の横アングル化とプッシュアップメニュー追加

- **Date**: 2026-07-14
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0020](docs/tasks/0020-20260708-video-angle-pushup-menu/plan.md)
- **PRs**: 未作成
- **Status**: Done

## 1. 実装サマリ（What Changed）

- `Resources/videos/squat.mp4` を横アングル版（`~/Desktop/pose_extraction/0001-0571.mp4`、トリミングなし）に差し替えた。
- `Resources/videos/pushup.mp4` を新規追加した。
- `Resources/training-menus.json` に `pushup` メニューを追加し、`squat` に `teacherVersion: 2` を追加した（squat.mp4差し替えによるキャリブレーションキャッシュ無効化のため）。
- `TrainingMenu.sampleData`（プレビュー用静的データ）も実データと同期させ、`pushup` エントリと `squat` の `teacherVersion: 2` を追加した。
- `PoseFinder.xcodeproj/project.pbxproj` に `pushup.mp4` を既存 `squat.mp4` / `plank.mp4` と同形式（PBXBuildFile + PBXFileReference + group + Resources phase の4箇所）で登録した。

### 追記（2026-07-14: 動画差し替えの訂正）

初回実装時、動画ファイルの中身をレンダリング済みファイル名（Desktop上の連番ファイル名）から誤って推測し、実際とは異なるメニューへ割り当てていた。ユーザーの実機確認で発覚し、以下のとおり訂正した。

- `~/Desktop/0001-0901.mp4` は当初プッシュアップとして採用したが、実際は**横アングルのプランク動画**だった → `Resources/videos/plank.mp4` として採用し直した。
- 横アングルのプッシュアップ動画は `~/Desktop/0001-0461.mp4` だった → `Resources/videos/pushup.mp4` として採用し直した。
- plank.mp4 の差し替えに伴い、`training-menus.json` の `plank` エントリと `TrainingMenu.sampleData` に `teacherVersion: 2` を追加した（squatと同じ理由でキャリブレーションキャッシュを無効化するため）。
- `plan.md` の決定事項・実装方針も訂正済み。
- `docs/specs/ui.md` のメニュー件数・お手本動画解決の記載を3件構成に更新した。
- `docs/tasks/draft.md` に採用結果を追記した。

## 2. 仕様の確定内容（Finalized Specs）

- `docs/specs/ui.md`: ホームのメニューは3件（スクワット基礎・プランク基礎・プッシュアップ基礎）、プッシュアップのセッションは `pushup.mp4` をお手本動画として解決する。
- Data: `training-menus.json` の `squat` / `plank` エントリは `teacherVersion: 2`。

## 3. 計画との差分（Deviation from Plan）

- プッシュアップ採用テイクの当初決定（`0001-0901.mp4`）は動画内容の確認不足による誤りだった。実機確認で発覚し、`0001-0461.mp4`（プッシュアップ）/ `0001-0901.mp4`（プランク）へ訂正した。詳細は「1. 実装サマリ」の追記を参照。
- スクワット横動画（トリミングなし）は決定どおり実装した。

## 4. テスト結果（Evidence）

- `ruby -rjson -e 'JSON.parse(File.read("Resources/training-menus.json")); puts "JSON OK"'`: 成功
- `plutil -lint PoseFinder.xcodeproj/project.pbxproj`: 成功
- `xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder -sdk iphonesimulator -destination generic/platform=iOS\ Simulator -destination-timeout 5 -derivedDataPath /tmp/PoseFinderDerivedData_0020 build`: 成功
- ビルド成果物確認: `PoseFinder.app/pushup.mp4`, `PoseFinder.app/plank.mp4`, `PoseFinder.app/squat.mp4`, `PoseFinder.app/training-menus.json` の含有を確認済み。動画差し替え訂正後、成果物内のファイルとソースファイルのMD5一致を確認済み。
- `xcodebuild test -only-testing:PoseFinderTests`: 既存 `TrainingMenuLocalDataSourceTests.testFetchTrainingMenus_returnsMenus()` がメニュー2件を前提にしていたため、3件（squat/plank/pushup）を検証するよう更新。更新後は成功。TrainingMenu系・PoseRuleEvaluator系ユニットテストも成功（`poseReplayLoadBenchmark_recordsMedianForThreeRuns` のみ本タスクと無関係の既知の低速テストとして失敗）。

受入基準（DoD）の充足状況:

- [x] `xcodebuild build` 成功、ビルド成果物に `pushup.mp4` と新 `squat.mp4`・`plank.mp4` が含まれる
- [x] 既存ユニットテスト（TrainingMenu系・PoseRuleEvaluator系）がグリーン
- [x] シミュレータ/実機: ホームに3メニュー表示、プッシュアップ詳細でお手本動画再生（squat/plank/pushupそれぞれ動画内容も正しいことを確認）
- [x] 実機: スクワット録画で新動画から教師Poseが検出され、棒人間オーバーレイが表示される（**Go判断**）
- [x] ~~実機: 差し替え後の初回起動でキャリブレーションが再実行される（teacherVersion更新の確認）~~ → **今回スキップ**。`bodyRatioConfigureButton` / `bodyRatioStatusLabel` は現状常に `isHidden = true`（`docs/specs/product.md` の非目標「先生別補正値やteacherVersion更新状態の常時表示」どおり）で、UI上に確認手段がない。teacherVersion不一致時の再計算ロジック（`ViewController.applyResolvedRatioForCurrentMenu()`）自体は0020で変更しておらず、0020で新たに触れた箇所でもないためリスクは低いと判断し、実機確認から除外した。
- [x] 旧セッションのセッション詳細が従来どおり表示できる

## 4.1 実機確認結果（2026-07-14）

- ホームに3メニュー表示、各お手本動画（squat=横スクワット、plank=横プランク、pushup=横プッシュアップ）とも内容が正しいことを確認。
- スクワット横アングル動画から教師Poseが検出され、棒人間オーバーレイが表示されることを確認（**Go**）。
- 旧セッションのセッション詳細表示に影響がないことを確認。
- teacherVersion更新によるキャリブレーション再計算はUI非表示のため確認対象から除外（§4 DoD参照）。

## 5. 運用ノート（Operational Notes）

- squat.mp4 / plank.mp4 の横アングル差し替えにより、両メニューの `teacherVersion` を 1→2 に上げたため、既存ユーザーの体格補正キャッシュは初回起動時に無効化され再キャリブレーションが走る。
- 既存セッションの `session.json` は旧 `teacherVersion` を保持するため、過去セッションの表示には影響しない。
- ロールバックする場合は `Resources/videos/squat.mp4` / `plank.mp4` を旧ファイルに戻し、`training-menus.json` の該当 `teacherVersion` を削除し、`pushup.mp4` 関連の変更（training-menus.json のエントリ、pbxproj登録、動画ファイル）を取り消す。

## 6. 既知の課題 / 次の改善（Known Issues / Follow-ups）

- 複数アングル切り替え対応（`videoFileName` の複数持ちへのモデル拡張）は非目標のまま。正面動画（`pose_extraction/0001-0570.mp4`）は将来資産として保留。
- プッシュアップ用の判定ルールJSON（`Resources/rules/pushup_rule.json`）は未実装。現状はどのメニューでもスクワットルールが評価される（0019の既知課題を継続）。
- レップカウント状態管理は別タスク候補（0021）。

## 7. 関連ドキュメント（Links）

- `docs/tasks/0020-20260708-video-angle-pushup-menu/plan.md`
- `docs/tasks/0020-20260708-video-angle-pushup-menu/tasks.md`
- `docs/tasks/draft.md`
- `docs/specs/ui.md`

## 8. 追記/正誤

- なし

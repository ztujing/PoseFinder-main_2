# IMPL-0016: UX評価用トレーニング素材整備

- **Date**: 2026-05-20
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0016](docs/tasks/0016-20260519-training-materials/plan.md)
- **PRs**: 未作成
- **Status**: Done

## 1. 実装サマリ（What Changed）

- トレーニングメニューを UX 評価用の暫定2メニュー（スクワット基礎 / プランク基礎）に整理した。
- `Resources/training-menus.json` と `TrainingMenu.sampleData` を `squat.mp4` / `plank.mp4` 参照に同期した。
- `Resources/videos/` 配下の2本の動画を Xcode の Copy Bundle Resources に登録した。
- アプリ起動時の素材コピー処理を、Documents 側の同名 `training-menus.json` / `.mp4` を置き換える形に変更した。
- 録画セッションのメタデータに、録画元メニューID、教師バージョン、お手本動画ファイル名を任意項目として保存するようにした。
- 録画画面の先生動画と教師Poseオーバーレイを、固定 `traning.mp4` ではなく選択メニューの `videoFileName` から生成するようにした。
- セッション詳細画面に、録画元メニューのお手本動画を録画動画とは別枠で表示するようにした。
- `docs/specs/ui.md` / `docs/specs/structure.md` / `docs/tasks/draft.md` を実装内容に合わせて更新した。

## 2. 仕様の確定内容（Finalized Specs）

- UI: ホームのトレーニングメニューは暫定でスクワット基礎・プランク基礎の2件を表示する。
- UI: メニュー詳細、録画画面、セッション詳細のお手本動画は、対象メニューの `videoFileName` を使って解決する。
- UI: 録画画面の教師Poseオーバーレイは、選択メニューのお手本動画から検出したPoseを使う。
- Data: `session.json` は既存セッション互換を維持するため、録画元メニュー情報を任意項目として保存する。
- Resource: `training-menus.json` と `Resources/videos/*.mp4` はバンドルから Documents へ同名置き換えコピーする。

## 3. 計画との差分（Deviation from Plan）

- 実装途中の実機確認で、セッション詳細のお手本動画は正しく表示される一方、録画画面の先生動画が固定 `traning.mp4` のままであることが分かった。
- そのため、録画画面側でも選択メニューの `videoFileName` を受け取り、同じ動画から教師Poseを検出する修正を追加した。
- `bg_blue.mp4` / `traning.mp4` の削除や整理は、当初計画どおり今回の対象外とした。

## 4. テスト結果（Evidence）

- `ruby -rjson -e 'JSON.parse(File.read("Resources/training-menus.json")); puts "JSON OK"'`
  - 結果: 成功
- `plutil -lint PoseFinder.xcodeproj/project.pbxproj`
  - 結果: 成功
- `xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder -sdk iphonesimulator -destination generic/platform=iOS\ Simulator -destination-timeout 5 -derivedDataPath /tmp/PoseFinderDerivedData build`
  - 結果: 成功
  - 備考: Pods の deployment target 警告は既存依存由来。
- `TrainingMenuLocalDataSourceTests`
  - 結果: 成功
- ビルド成果物確認
  - 結果: `training-menus.json`, `squat.mp4`, `plank.mp4` の含有を確認済み。
- 実機確認
  - 結果: セッション詳細で選択メニューのお手本動画が表示されることを確認済み。
  - 結果: 録画画面で選択メニューのお手本動画と教師Poseオーバーレイが表示されることを確認済み。

受入基準:

- [x] ホーム表示対象が暫定2メニューに整理されている
- [x] 各メニューが実在動画を参照している
- [x] 動画が Copy Bundle Resources に登録されている
- [x] Documents 側の同名旧素材が置き換えられる
- [x] 録画画面の先生動画と教師Poseが録画元メニューに対応している
- [x] セッション詳細で録画元メニューのお手本動画を表示できる
- [x] specs が実装内容と一致している

## 5. 運用ノート（Operational Notes）

- 既存 Documents 側に別名の旧動画が残る可能性はあるが、現在のメニューJSONから参照されない限り利用されない。
- 同名 `squat.mp4` / `plank.mp4` を差し替えた場合、アプリ起動時に Documents 側へ上書きコピーされる。
- 既存セッションに録画元メニュー情報がない場合、セッション詳細のお手本動画は表示されない。
- 録画画面は `RecordingSessionContainerView` から渡された `teacherVideoFileName` を優先し、欠落時のみメニューIDの既定値を使う。

## 6. 既知の課題 / 次の改善（Known Issues / Follow-ups）

- 追加動画が揃った段階で、3〜4メニューへ拡張するか判断する。
- `bg_blue.mp4` / `traning.mp4` の整理要否を判断する。
- 将来的にメニューを増やす場合、録画画面の欠落時フォールバックを JSON ベースに寄せるか検討する。

## 7. 関連ドキュメント（Links）

- [PLAN-0016](docs/tasks/0016-20260519-training-materials/plan.md)
- [TASKS-0016](docs/tasks/0016-20260519-training-materials/tasks.md)
- [UI Spec](docs/specs/ui.md)
- [Structure Spec](docs/specs/structure.md)
- [Draft](docs/tasks/draft.md)

## 8. 追記/正誤

- 2026-05-26: 実機確認で、撮影画面表示直後にカウントダウンが始まりカメラ位置合わせが間に合わない問題を確認したため、録画前にカメラ位置合わせ待機を追加した。カメラ初期位置はインカメラに変更し、タップまたは音声検知で5秒カウントダウンを開始する仕様に更新した。

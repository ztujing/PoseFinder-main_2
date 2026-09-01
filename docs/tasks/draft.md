# 0016素材整備ドラフト

## 1. 目的

- UX評価前に、実利用に近いトレーニングメニュー素材を準備する。
- メニュー一覧、各メニューのお手本動画、説明文、チェックポイントを揃える。
- 正式な `0016` Plan は、メニュー候補と動画素材が揃った段階で作成する。

## 2. 既存構成の確認結果

- メニュー定義: `Resources/training-menus.json`
- JSON 形式: ルートに `trainings` 配列を持つオブジェクト
- 読み込み順: `trainings` 配列の順序がホームの表示順になる想定
- 必須項目: `id`, `title`, `description`, `focusPoints`
- 任意項目: `estimatedDurationMinutes`, `videoFileName`, `teacherVersion`
- `teacherVersion` は未指定時に `1` になる
- 現在のメニュー数: 2件（スクワット基礎、プランク基礎）
- 現在の動画指定: `squat.mp4`, `plank.mp4`
- 現在の bundle 登録済み動画: `bg_blue.mp4`, `traning.mp4`, `squat.mp4`, `plank.mp4`
- `Resources/videos/` に `squat.mp4`, `plank.mp4` を配置済み

## 3. 動画リソース仕様

- `TrainingMenuDetailViewModel.videoURL()` は次の順で動画を探す。
- 1. `Documents/PoseFinderTrainingMenus/videos/<videoFileName>`
- 2. app bundle の `videos/<videoFileName>`
- 3. app bundle ルートの `<videoFileName>`
- `TrainingMenuLocalDataSource.getVideoURL(for:)` は Documents 側の `videos/` のみを返す。
- `AppDelegate` は初回起動時に bundle 内の `training-menus.json` と `.mp4` を `Documents/PoseFinderTrainingMenus/` へコピーする。
- 現在のコピー処理は、起動時にバンドル側の `training-menus.json` と `.mp4` を Documents 側へ置き換えコピーする。
- 素材更新時は、同名の古い `training-menus.json` / 動画が残らない。別名の旧動画は残る可能性があるが、メニュー JSON から参照されなければ利用されない。
- 録画セッションは、録画元メニューID・教師バージョン・教師動画ファイル名を `session.json` に保存する。
- セッション詳細ではこの情報を使い、対象メニューのお手本動画を表示する。例: プランクのセッションでは `plank.mp4` を表示する。
- 録画画面の先生動画と棒人間オーバーレイも、対象メニューのお手本動画から生成する。例: プランク録画では `plank.mp4` を再生し、その動画から教師Poseを検出する。

## 4. 素材作成ルール案

- `id` は英小文字ケバブケースにする。
- `title` は日本語で 10〜20文字程度にする。
- `description` は 1〜2文にする。
- `focusPoints` は 3〜5項目に絞る。
- `estimatedDurationMinutes` は整数で指定する。
- `videoFileName` は拡張子込みのファイル名にする。
- お手本動画は `.mp4` を基本にする。
- お手本動画は `Resources/videos/` 配下に置く方針を第一候補にする。
- Xcode の Copy Bundle Resources へ動画ファイルを登録する必要がある。
- 実機確認時は、Documents 側の旧素材が残っていないか確認する。

## 5. MVP評価用メニュー候補

### 候補A: 既存メニューを実素材化する最小構成

| id | title | 動画ファイル候補 | 目的 |
| --- | --- | --- | --- |
| `squat-basic` | スクワット基礎 | `squat-basic.mp4` | 下半身フォームと膝・股関節の連動確認 |
| `deadlift-basic` | デッドリフト基礎 | `deadlift-basic.mp4` | ヒップヒンジと背中の保持確認 |
| `pushup-basic` | プッシュアップ基礎 | `pushup-basic.mp4` | 体幹の一直線保持と肘角度の確認 |

### 候補B: 自重中心で撮影しやすい構成（現時点の暫定採用は2件）

| id | title | 動画ファイル候補 | 目的 |
| --- | --- | --- | --- |
| `squat-basic` | スクワット基礎 | `squat-basic.mp4` | 正面または斜め前から全身を確認しやすい |
| `lunge-basic` | ランジ基礎 | `lunge-basic.mp4` | 左右差と膝の向きを確認しやすい |
| `pushup-basic` | プッシュアップ基礎 | `pushup-basic.mp4` | 横方向から姿勢の崩れを確認しやすい |
| `plank-basic` | プランク基礎 | `plank-basic.mp4` | 静的姿勢で Pose 同期表示を確認しやすい |

### 暫定採用: 用意済み動画2本構成

| id | title | 動画ファイル | 目的 |
| --- | --- | --- | --- |
| `squat` | スクワット基礎 | `squat.mp4` | 下半身フォームと膝・股関節の連動確認 |
| `plank` | プランク基礎 | `plank.mp4` | 静的姿勢で Pose 同期表示を確認 |

## 6. 各メニュー文案

### スクワット基礎

- `id`: `squat-basic`
- `title`: `スクワット基礎`
- `description`: `下半身の安定性と膝の向きを確認する基本メニューです。しゃがむ深さよりも、姿勢を保って動作を反復できることを優先します。`
- `focusPoints`:
  - `膝がつま先と同じ方向を向いている`
  - `背中が丸まらない`
  - `かかとが浮かない`
  - `しゃがむ深さが毎回そろっている`
- `estimatedDurationMinutes`: `3`
- `videoFileName`: `squat-basic.mp4`

### プランク基礎

- `id`: `plank`
- `title`: `プランク基礎`
- `description`: `体幹を安定させ、頭から足まで一直線を保つ感覚を確認する基本メニューです。静止姿勢の崩れを観察しやすいよう、姿勢の保持を優先します。`
- `focusPoints`:
  - `頭から足まで一直線を保っている`
  - `腰が落ちたり反ったりしていない`
  - `肩の真下に肘を置いている`
  - `呼吸を止めずに姿勢を保っている`
- `estimatedDurationMinutes`: `3`
- `videoFileName`: `plank.mp4`

### デッドリフト基礎

- `id`: `deadlift-basic`
- `title`: `デッドリフト基礎`
- `description`: `股関節を後ろへ引くヒップヒンジ動作を確認するメニューです。腰を反らせすぎず、背中を安定させたまま動作します。`
- `focusPoints`:
  - `背中をまっすぐ保っている`
  - `股関節から上体を倒している`
  - `膝が前に出すぎない`
  - `バーまたは手元が身体から離れすぎない`
- `estimatedDurationMinutes`: `3`
- `videoFileName`: `deadlift-basic.mp4`

### プッシュアップ基礎

- `id`: `pushup-basic`
- `title`: `プッシュアップ基礎`
- `description`: `上半身を押す動作と体幹の安定性を確認する基本メニューです。回数よりも、頭から足までの一直線を保つことを優先します。`
- `focusPoints`:
  - `頭から足まで一直線を保っている`
  - `肘が開きすぎていない`
  - `胸を床に近づけている`
  - `腰が落ちたり反ったりしていない`
- `estimatedDurationMinutes`: `3`
- `videoFileName`: `pushup-basic.mp4`

## 7. 0016 Plan 作成前に決めること

- MVP評価用メニューは暫定で 2 件にする。追加動画が揃ったら 3〜4 件へ拡張するか決める。
- バーベル種目を含めるか、自重中心にするか
- お手本動画を新規撮影するか、既存素材を流用するか
- 動画の撮影方向を正面・横・斜めのどれに統一するか
- 動画ファイルの配置は `Resources/videos/` に寄せる
- Documents へのコピー処理は上書き対応にする
- `training-menus.json` の既存3件はいったん2件へ置き換える

## 8. 次の作業候補

- 実際に用意できる動画ファイル名の確定
- 採用するメニュー候補の確定
- `Resources/training-menus.json` の更新案作成
- `Resources/videos/` への動画配置方針の確定
- Xcode の Copy Bundle Resources への登録方法確認
- 素材が揃った段階で `0016` の正式 Plan 作成

## 9. 0020 採用結果（2026-07-14）

- `squat.mp4` を横アングル版（`~/Desktop/pose_extraction/0001-0571.mp4`、トリミングなし）に差し替え、`teacherVersion` を `2` に更新した。
- `pushup.mp4`（`~/Desktop/0001-0901.mp4`、30秒版）を追加し、`pushup-basic` ではなく既存慣習に合わせ `id: pushup` として登録した。文案は本ファイル §6 の `pushup-basic` 文案をそのまま流用した。
- メニューは `squat` / `plank` / `pushup` の3件構成になった。
- 詳細は `docs/tasks/0020-20260708-video-angle-pushup-menu/` を参照。

## 10. 0021 フォローアップ候補（2026-09-01）

- 0021 で姿勢評価ルールをメニュー別に解決する仕組み（`PoseRuleResolver`）を導入したが、`plank` / `pushup` のルールファイルは未整備のまま（`resourceNotFound` → 無評価）。
- 次タスク候補: `plank_rule.json` / `pushup_rule.json` の新規作成。
  - `plank`: 体幹の一直線保持（肩-腰-足首の角度）、腰の落ち/反りの検出。
  - `pushup`: 肘角度のフェーズ判定、頭-足の一直線保持。
  - `PoseRuleEvaluator` の既存スキーマ（phase / metrics / scoreMultiplier / feedbackMessages）をそのまま流用できるか、指標の追加が必要かを設計時に確認する。
  - `ScaledPoseHelper.squatRuleMetrics(from:)` は膝角度・股関節角度のみ算出しているため、plank/pushup 向け指標の追加が必要。
- 詳細は `docs/tasks/0021-20260819-menu-scoped-pose-rule/` を参照。

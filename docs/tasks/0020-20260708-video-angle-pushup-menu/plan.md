# PLAN-0020: お手本動画の横アングル化とプッシュアップメニュー追加

- **Date**: 2026-07-08
- **Owner**: @tujing
- **Scope**: FE | Docs
- **Status**: Approved（2026-07-11 決定事項確定）

## 1. 背景 / 目的（Context & Goals）

- Blenderで作成済みの動画資産（スクワット正面/横、プッシュアップ横×3テイク）がDesktopに未使用のまま残っている。
- 0019で導入した `squat_rule.json` は `"view": "side"`（横から撮影）を前提に膝・股関節角度を判定するが、現在のお手本動画 `squat.mp4` は斜め前アングルであり、利用者が真似る構図とルール判定に最適な構図が一致していない。
- プッシュアップは `docs/tasks/draft.md` に文案（`pushup-basic`）が用意済みだがメニュー未実装。横アングル動画がありそのまま活用できる。
- ゴール:
  1. スクワットのお手本動画を横アングル版に差し替え、ルール評価と構図を整合させる。
  2. プッシュアップメニューを追加し、メニューを3件に拡張する。

## 2. 非目標（Non-Goals）

- 複数アングル切り替え対応（`videoFileName` の複数持ちへのモデル拡張）。正面動画（`pose_extraction/0001-0570.mp4`）は将来資産として保留。
- プッシュアップ用の判定ルールJSON追加（`Resources/rules/pushup_rule.json`）。
- メニューIDに応じたルール評価の切り替え（0019の既知課題。現状はどのメニューでもスクワットルールが評価されるが、体幹が一直線のプッシュアップ姿勢は膝・股関節角度がstartフェーズに合致するため実害は小さい。恒久対応は別タスク）。
- レップカウント状態管理（別タスク候補 0021）。

## 3. 影響範囲（Impact）

- UI: ホームのメニュー一覧が2件→3件。メニュー詳細・録画・セッション詳細はデータ駆動のため変更不要。
- データ: `Resources/training-menus.json` 更新、`Resources/videos/` に動画追加/差し替え、pbxproj（Copy Bundle Resources）更新。
- **キャリブレーションキャッシュ**: 起動時にバンドル動画がDocumentsへ上書きコピーされるが、先生別体格補正キャッシュは `teacherVersion` 単位。**squat.mp4を差し替える場合は `teacherVersion` を 1→2 に上げてキャッシュを無効化する必要がある**（`TrainingMenu.swift:46` 未指定時デフォルト1）。
- セッション互換: 既存セッションの `session.json` は旧 `teacherVersion` を保持するため、過去セッションの表示には影響しない。

## 4. 代替案とトレードオフ（Alternatives & Trade-offs）

- 案A: 斜めアングルを維持し、プッシュアップ追加のみ → ルール判定との構図不整合が残るため却下。
- 案B: 横アングルを別メニュー（スクワット横）として追加 → メニューが冗長になり、MVP評価の焦点がぼけるため却下。
- 案C（採用）: `squat.mp4` を横アングル版に差し替え（teacherVersion更新）＋プッシュアップ追加。

## 5. 実装方針（Design Overview）

- 動画リソースの流れ（`docs/tasks/draft.md` §3 で正本化済み）:
  - `AppDelegate` が起動時にバンドルの `training-menus.json` と `.mp4` を `Documents/PoseFinderTrainingMenus/` へ上書きコピー。
  - `TrainingMenuDetailViewModel.videoURL()` は Documents → bundle `videos/` → bundle ルートの順に解決。
- 採用動画（Desktop上のBlenderレンダリング）:
  - スクワット横: `~/Desktop/pose_extraction/0001-0571.mp4`（19秒・1080×1920）→ `Resources/videos/squat.mp4` として差し替え（**トリミングなし・そのまま使用**）
  - プランク横: `~/Desktop/0001-0901.mp4` → `Resources/videos/plank.mp4` として差し替え（2026-07-14訂正: 当初プッシュアップ用として採用したが実際は横アングルのプランク動画と判明。差し替えに伴い `teacherVersion` を 2 に更新）
  - プッシュアップ横: `~/Desktop/0001-0461.mp4` → `Resources/videos/pushup.mp4`（2026-07-14訂正: 当初 `0001-0901.mp4` を採用決定としたが誤り。実際の横アングルプッシュアップは `0001-0461.mp4`。`0001-0300.mp4` は不採用）
- メニューIDは既存慣習（`squat`, `plank`）に合わせ `pushup` とする（draft.md の `pushup-basic` 案から変更）。文案は draft.md §6 を流用。

## 6. 実装手順（Implementation Steps）

1. ブランチ `feature/0020-video-angle-pushup-menu` を main から作成
2. 動画の選定・変換
   - プッシュアップ採用テイクを決定（0901/0300/0461 を再生して確認）
   - 必要ならトリミング（現行お手本は8秒前後。19秒/30秒をそのまま使うか要判断）
3. `Resources/videos/squat.mp4` を横アングル版で置き換え
4. `Resources/videos/pushup.mp4` を追加
5. `Resources/training-menus.json` 更新
   - squat: `teacherVersion: 2` を追加
   - pushup エントリ追加（draft.md §6 の文案、`videoFileName: "pushup.mp4"`）
6. `PoseFinder.xcodeproj/project.pbxproj` に `pushup.mp4` のファイル参照＋Resourcesビルドフェーズ登録（既存 squat.mp4/plank.mp4 と同形式: PBXBuildFile + PBXFileReference + group + Resources phase の4箇所）
7. ドキュメント更新（§9 参照）

## 7. テスト計画 / 受入基準（Test Plan / Acceptance Criteria）

- [ ] `xcodebuild build` 成功、ビルド成果物に `pushup.mp4` と新 `squat.mp4` が含まれる
- [ ] 既存ユニットテスト（TrainingMenu系・PoseRuleEvaluator系）がグリーン
- [ ] シミュレータ/実機: ホームに3メニュー表示、プッシュアップ詳細でお手本動画再生
- [ ] 実機: スクワット録画で新動画から教師Poseが検出され、棒人間オーバーレイが表示される
- [ ] 実機: 差し替え後の初回起動でキャリブレーションが再実行される（teacherVersion更新の確認）
- [ ] 旧セッションのセッション詳細が従来どおり表示できる

## 8. ロールバック / リスク / 監視（Rollback, Risks, Monitoring）

- ロールバック: 動画ファイルとJSONをrevertするだけで戻る（スキーマ変更なし）。
- リスク1: 横アングルはPoseNetの関節検出信頼度が斜めと異なる可能性 → 実機で教師Pose検出を必ず確認。検出が不安定なら差し替えを保留し斜めを維持。
- リスク2: 長尺動画（19〜30秒）による録画フローの体感変化 → 必要ならトリミング。
- リスク3: Documentsに残る旧素材 → 上書きコピー仕様のため同名は置き換わる（draft.md §3）。実機確認時に旧素材残留をチェック。

## 9. 生成/更新すべきドキュメント（Artifacts to Produce）

- `docs/tasks/0020-20260708-video-angle-pushup-menu/impl-report.md`
- `docs/specs/product.md`（メニュー3件化）/ `docs/specs/ui.md`（ホーム一覧の記載）
- `docs/tasks/draft.md` へ採用結果の追記（または本タスクへの引き継ぎを明記）
- `docs/release-notes.md`

## 10. 参照（References）

- `docs/tasks/draft.md`（動画リソース仕様・プッシュアップ文案）
- `docs/tasks/0016-20260519-training-materials/`（メニュー2件化の経緯）
- `docs/tasks/0019-20260630-squat-rule-json/`（`view: side` 前提のルール評価）
- 動画資産の所在: `~/Desktop/pose_extraction/0001-0570.mp4`（スクワット正面・保留）、`0001-0571.mp4`（スクワット横）、`~/Desktop/0001-0901.mp4` / `0001-0300.mp4` / `0001-0461.mp4`（プッシュアップ横・要選定）

## 決定事項（2026-07-11 確定、2026-07-14 訂正）

1. ~~プッシュアップの採用テイク: `0001-0901.mp4`（30秒版）~~ → **訂正: `0001-0901.mp4` は横アングルのプランク動画と判明。`plank.mp4` として採用し、プッシュアップは `0001-0461.mp4` を採用。**
2. スクワット横動画（19秒）: **トリミングせずそのまま使用**
3. スクワット差し替えの最終判断のみ未確定（実機での教師Pose検出確認後にGo/No-Go）
4. プランク差し替え（`0001-0901.mp4`）に伴い、`teacherVersion` を 2 に更新（squatと同様の理由）

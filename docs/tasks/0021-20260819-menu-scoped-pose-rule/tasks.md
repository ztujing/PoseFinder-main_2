# TASKS-0021: メニュー別姿勢評価ルール適用

- **Date**: 2026-08-19
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0021](plan.md)
- **Scope**: BE(ロジック) | Docs
- **Status**: Done

## 1. 準備 / セットアップ

- [x] `feature/0021-20260819-menu-scoped-pose-rule` ブランチ作成

## 2. 実装タスク（Implementation Tasks）

- [x] `ScaledPoseHelper` の改修
  - [x] `private static let squatRule` の削除
  - [x] `init(teacherPose:studentPose:exerciseRule:)` へ変更（`exerciseRule` を必須引数化）
  - [x] `applySquatRuleScoreIfNeeded` → `applyRuleScoreIfNeeded(baseScore:)` へリネームし、`exerciseRule` がnilならbaseScoreを返すよう変更

- [x] `ViewController` の改修
  - [x] `recordingPoseRule: ExerciseRule?` プロパティ追加
  - [x] `resolvePoseRuleForCurrentMenu()` 新設。ルール解決ロジック自体は `PoseRuleResolver`（`PoseFinder/App/Services/PoseRuleResolver.swift`）に切り出し（`resourceNotFound`はnil扱い、`decodingFailed`/`loadingFailed`は警告ログ出力の上nil扱い）
  - [x] `viewDidLoad()` から `resolvePoseRuleForCurrentMenu()` を呼び出し
  - [x] `ScaledPoseHelper` 呼び出し2箇所に `exerciseRule: recordingPoseRule` を追加
- [x] `-UseLegacyUI` 導線の回帰対応（Codexレビュー反映後の設計）
  - [x] `PoseRuleResolver.resolve(menuID:legacyFallbackMenuID:)` を追加。`menuID` が `nil` の場合のみ `legacyFallbackMenuID` を使う（`menuID` 非nil時は無視し、ルール未整備メニューが誤ってフォールバック評価を受けないようにする）
  - [x] `ViewController.usesLegacyDefaultPoseRule: Bool` を追加し、`resolvePoseRuleForCurrentMenu()` から `legacyFallbackMenuID: usesLegacyDefaultPoseRule ? "squat" : nil` を渡す
  - [x] `LegacyRootView.makeUIViewController` で `ViewController` 取得時に `usesLegacyDefaultPoseRule = true` を設定（`recordingMenuID` は変更しない。先生動画解決・体格補正キャッシュのmenuID依存挙動を変えないため）

## 3. テスト / 品質確認

- [x] `applyRuleScoreIfNeeded` の単体テスト追加（nilルール／phase一致／phase不一致／metrics不足の4パターン）
- [x] `PoseRuleLocalDataSourceTests.swift` 新規追加（squat/squat_basic成功、plank/pushupのresourceNotFound）
- [x] `PoseRuleResolverTests.swift` 新規追加（squatはnon-nil、plank/pushupはnil、menuID nilもnil、legacyFallbackMenuIDはmenuID nil時のみ適用されplank等の明示指定時は無視される）
- [x] `xcodebuild build`（iphonesimulator）成功確認
- [x] `xcodebuild build-for-testing`（iphonesimulator）成功確認（`PoseRuleResolver`のlegacyフォールバック対応・pbxproj登録変更なし後の再ビルドも成功、新規/既存テストのコンパイル確認）
- [x] 既存ユニットテスト（TrainingMenu系・PoseRuleEvaluator系）のグリーン確認 — ユーザーがXcode上で実行（legacyフォールバック対応前の版）。`PoseFinderTests` 10件中、新規/既存の関連テスト（`ScaledPoseHelperTests` / `PoseRuleLocalDataSourceTests` / `PoseRuleResolverTests` / `PoseRuleEvaluatorTests`）はすべて成功。`poseReplayLoadBenchmark_recordsMedianForThreeRuns` のみ失敗したが、0010由来のタイミング依存ベンチマークで本タスクと無関係の既知の低速テスト（0020 impl-report §4に同様の記録あり）。
- [x] `PoseRuleResolverTests` 追加2件（legacyフォールバック関連）のXcode上での実行確認 — 2026-09-01 ユーザーがXcode `Cmd+U`（実機 iPhone SE 3rd gen）で実行。`PoseRuleResolverTests` 6件（`testResolve_nilMenuID_withLegacyFallback_returnsFallbackRule` / `testResolve_nonNilMenuID_ignoresLegacyFallback` を含む）／`ScaledPoseHelperTests` 4件／`PoseRuleLocalDataSourceTests` 4件／`PoseRuleEvaluatorTests` 10件はすべて成功。全体は 39 passed / 2 failed で、失敗は `poseReplayLoadBenchmark_recordsMedianForThreeRuns`（0010由来のタイミング依存）と `PoseFinderUITests/testPoseSyncPlayback`（0007由来の実機で不安定なUIテスト）のみ。両失敗は 2026-08-19 の実行と同一で本タスクによるリグレッションではないことを確認済み。
- [x] 手動確認（2026-09-01、実機 iPhone SE 3rd gen、`resolvePoseRuleForCurrentMenu()` で `v self.recordingMenuID` / `v self.usesLegacyDefaultPoseRule` / `v self.recordingPoseRule` を確認）
  - [x] squatメニュー録画でルール評価が従来どおり効くこと — `recordingMenuID="squat"` / `usesLegacyDefaultPoseRule=false` / `recordingPoseRule` = `squat_basic` ルール（非nil、3 phases・qualityRules・scoring 一式ロード済み）
  - [x] plank/pushupメニュー録画でルール評価によるスコア変化が発生しないこと — `recordingMenuID="plank"` / `"pushup"` いずれも `recordingPoseRule=nil`（評価スキップ）
  - [x] `-UseLegacyUI` 起動でもスクワット評価が従来どおり効くこと — `recordingMenuID=nil` / `usesLegacyDefaultPoseRule=true` / `recordingPoseRule` = `squat_basic` ルール（フォールバック経由、非nil）

## 4. ドキュメント / レビュー準備

- [x] `docs/specs/structure.md` 更新（ルール解決の設計変更を反映）
- [x] `docs/specs/tech.md` 更新（同上）
- [ ] `impl-report.md` は別途指示があるまで作成しない

## 5. マージ / アフターケア

- [ ] PR作成（ユーザー指示があった場合）
- [ ] `impl-report.md` を `Done` に更新（別タスクとして実施）
- [x] フォローアップ課題の登録（`plank_rule.json` / `pushup_rule.json` 作成は別タスク候補として `docs/tasks/draft.md` §10 へ記載、2026-09-01）

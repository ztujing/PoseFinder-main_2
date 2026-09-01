# PLAN-0021: メニュー別姿勢評価ルール適用

- **Date**: 2026-08-19
- **Owner**: @tujing
- **Scope**: BE(ロジック) | Docs
- **Status**: Approved

## 1. 背景 / 目的（Context & Goals）

- 0019（スクワットJSONルール判定）で `ScaledPoseHelper` に `squat_rule.json` 固定読み込みを実装し、0020（お手本動画横アングル化+プッシュアップメニュー追加）で `plank` / `pushup` メニューを追加した際、ルール評価の切り替えは意図的に非目標として先送りされた（0019/0020 impl-report の既知課題）。
- 現状 `ScaledPoseHelper.swift:13` で `squatRule` を `exerciseID: "squat_basic"` 固定で読み込み、`getScaledPose()` 内で無条件に評価・スコア反映している。そのため plank / pushup メニューの録画でも "squat_basic" のスクワット向け閾値（膝角度・股関節角度）がスコアに乗ってしまう。
- ゴール: メニューごとに対応するルールのみを評価し、ルール未整備メニューでは評価をスキップする（＝現状の誤発火を解消する）。

## 2. 非目標（Non-Goals）

- `plank_rule.json` / `pushup_rule.json` の新規作成（ルールファイル自体は未着手のまま。ルール未整備メニューは評価をスキップする挙動を維持）。
- メニューIDに応じたUI/フィードバック表示の追加。
- 既存保存済みセッションのスコア再計算。

## 3. 影響範囲（Impact）

- ロジック: `PoseFinder/Pose/ScaledPoseHelper.swift`、`PoseFinder/UI/ViewController.swift`
- テスト: `PoseFinderTests`
- ドキュメント: `docs/specs/structure.md`、`docs/specs/tech.md`
- データ/スキーマ変更: なし
- 既存セッション: 本修正は新規録画の `pose.ndjson` のスコア計算にのみ影響し、既存保存済みセッションのスコアは再計算されない。

## 4. 代替案とトレードオフ（Alternatives & Trade-offs）

- 案A: `ScaledPoseHelper` 内でメニューIDごとにルールをキャッシュして読み込む
  → `ScaledPoseHelper` はフレームごとに生成されるため、キャッシュを持たせても構築コストの回避以外に効果が薄く、`[String: ExerciseRule?]` のような nilキャッシュはDictionaryの仕様上（`nil`代入でキー削除）実装ミスを誘発する。却下。
- 案B（採用）: `ViewController` が録画セッションのライフサイクル管理者として、`recordingMenuID` 確定時に1回だけルールを解決し、`ScaledPoseHelper` へ都度渡す
  → `applyResolvedRatioForCurrentMenu()` と同じパターンを踏襲でき、フレームごとの無駄な探索が発生しない。

## 5. 実装方針（Design Overview）

- ルール解決の責務を `ViewController`（録画セッションのライフサイクル管理者）に寄せ、`ScaledPoseHelper` はフレームごとに軽量に「渡された `ExerciseRule?` を評価するだけ」の役割に限定する。
- `PoseRuleLocalDataSource.loadRule(exerciseID:)` の既存エラー種別（`resourceNotFound` / `decodingFailed` / `loadingFailed`）を活かし、想定内の欠損（ルール未整備メニュー）と異常系（JSON破損等）を区別してログに残す。
  - `resourceNotFound` → 想定内として黙って `nil` 扱い。
  - `decodingFailed` / `loadingFailed` → `print("Pose rule load failed: ...")` で警告ログを出したうえで `nil` 扱い（スコア計算は継続、既存スコアを維持）。
- `ScaledPoseHelper.init` の `exerciseRule: ExerciseRule?` は必須引数とする（デフォルト`nil`にすると呼び出し側の更新漏れを検出できないため）。

## 6. 実装手順（Implementation Steps）

1. `PoseFinder/Pose/ScaledPoseHelper.swift`
   - `private static let squatRule = ...` を削除。
   - `init(teacherPose:studentPose:exerciseRule:)` とし、`exerciseRule: ExerciseRule?` を必須の格納プロパティとして保持。
   - `applySquatRuleScoreIfNeeded` を `applyRuleScoreIfNeeded(baseScore:)` にリネームし、`guard let rule = exerciseRule else { return baseScore }` として評価。
2. `PoseFinder/App/Services/PoseRuleResolver.swift`（新規）
   - `menuID: String?` から `ExerciseRule?` を解決する小さな `struct`。`resourceNotFound` はnil扱い、`decodingFailed`/`loadingFailed`は警告ログを出したうえでnil扱い。ロジックをViewControllerから切り出すことで、Storyboard/UIKitに依存せず単体テスト可能にする。
   - `resolve(menuID:legacyFallbackMenuID:)`: `legacyFallbackMenuID` は `menuID` が `nil` の場合にのみ用いる（`menuID` が非nilなら無視。ルール未整備メニューがフォールバック評価を誤って受けないようにするため）。
3. `PoseFinder/UI/ViewController.swift`
   - `recordingPoseRule: ExerciseRule?` プロパティを追加。
   - `usesLegacyDefaultPoseRule: Bool`（既定`false`）プロパティを追加。`-UseLegacyUI` 用の「姿勢評価ルールのみスクワットを既定値にする」フラグ。`recordingMenuID` には影響しない。
   - `resolvePoseRuleForCurrentMenu()` を新設し、`viewDidLoad()` の `applyResolvedRatioForCurrentMenu()` 呼び出し付近で1回呼ぶ。内部で `PoseRuleResolver().resolve(menuID: recordingMenuID, legacyFallbackMenuID: usesLegacyDefaultPoseRule ? "squat" : nil)` を利用。
   - `ScaledPoseHelper` 呼び出し2箇所（旧: 1230行目・1298行目）に `exerciseRule: recordingPoseRule` を追加。
4. `PoseFinder/App/PoseFinderApp.swift`
   - `LegacyRootView.makeUIViewController` で `storyboard.instantiateInitialViewController()` の結果を `ViewController` にキャストできた場合、`usesLegacyDefaultPoseRule = true` を設定する。
   - `recordingMenuID` は変更しない（`-UseLegacyUI` はメニュー選択導線を経由しないため従来どおり `nil` のまま）。先生動画解決（`defaultTeacherVideoFileName(for:)`）や体格補正キャッシュ（`menuCalibrationStore` / `applyResolvedRatioForCurrentMenu()`）は `recordingMenuID` に依存する既存挙動であり、これらを変えないことを優先し、姿勢評価ルールのみ `PoseRuleResolver` のlegacyフォールバックで解決する設計に変更した（初期案で `recordingMenuID = "squat"` を設定する方式を検討したが、副作用が大きいため不採用）。
5. ユニットテスト追加
   - `applyRuleScoreIfNeeded(baseScore:)` の単体テスト（`ScaledPoseHelperTests.swift`）
   - `PoseRuleLocalDataSourceTests.swift` 新規追加
   - `PoseRuleResolverTests.swift` 新規追加（`resolvePoseRuleForCurrentMenu()` が薄いラッパーになったことで、Storyboard依存なしにルール解決ロジックを検証できる。legacyフォールバックの有無・優先順位も検証）
6. `docs/specs/structure.md` / `docs/specs/tech.md` 更新
7. ビルド・テスト実行

## 7. テスト計画 / 受入基準（Test Plan / Acceptance Criteria）

- `applyRuleScoreIfNeeded(baseScore:)` の単体テスト:
  - `exerciseRule: nil` → `baseScore` をそのまま返す
  - squatルール + フェーズ不一致 → `baseScore * multiplier` になる
  - metrics 不足（関節が揃わない Pose）→ `baseScore` をそのまま返す
- `PoseRuleLocalDataSource` の読み込み結果テスト:
  - `squat` / `squat_basic` → `squat_rule.json` を正常に読み込める
  - `plank` / `pushup` → `resourceNotFound` を投げる
- 受入チェックリスト（DoD）
  - [ ] 既存ユニットテスト（TrainingMenu系・PoseRuleEvaluator系）がグリーン
  - [ ] `xcodebuild build`（iphonesimulator）成功
  - [ ] squat 録画で従来どおりルール評価が効く（実機/シミュレータ確認、ユーザー側で実施）
  - [ ] plank/pushup 録画でルール評価によるスコア変化が発生しない（誤発火解消、ユーザー側で実施）

## 8. ロールバック / リスク / 監視（Rollback, Risks, Monitoring）

- ロールバック: `ScaledPoseHelper.swift` と `ViewController.swift` の差分を revert すれば旧挙動（squat固定ルール）に戻る（スキーマ変更なし）。
- リスク: `recordingMenuID` が録画途中で変わることは想定していない（既存の `applyResolvedRatioForCurrentMenu()` と同様の前提）。
- Operational Notes: 本修正は新規録画の `pose.ndjson` のスコア計算にのみ影響し、既存保存済みセッションのスコアは再計算されない。

## 9. 生成/更新すべきドキュメント（Artifacts to Produce）

- `docs/tasks/0021-20260819-menu-scoped-pose-rule/impl-report.md`（別途指示があるまで作成しない）
- `docs/specs/structure.md` / `docs/specs/tech.md`

## 10. 参照（References）

- `docs/tasks/0019-20260630-squat-rule-json/`
- `docs/tasks/0020-20260708-video-angle-pushup-menu/`

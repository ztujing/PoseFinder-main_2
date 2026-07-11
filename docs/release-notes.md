# Release Notes

## 2026-06-30

### 0019: スクワットJSONルール判定

- `Resources/rules/squat_rule.json` を追加し、`knee_angle` / `hip_angle` によるフェーズ照合と品質ルールに基づくフィードバック・スコア倍率計算を実装。
- `PoseRuleEvaluator` / `PoseRuleLocalDataSource` を新設し、`ScaledPoseHelper` の既存スコア計算にJSONルール評価を追加で反映。
- レップの最下点角度（`knee_angle_at_bottom` / `hip_angle_at_bottom`）が未実装のまま現在角度をフォールバック値として使っていたため、直立時にも品質ルール `too_shallow` が常時誤発火するバグを修正（2026-07-07）。フォールバックを廃止し、bottom系メトリクス未供給時は品質ルールを発火させないよう変更。回帰テスト `PoseRuleEvaluatorTests` を追加。
- レップカウントの状態管理とフィードバックのUI表示は未実装（次タスク候補）。

## 2026-05-20

### 0016: UX評価用トレーニング素材整備

- ホームのトレーニングメニューを暫定2件（スクワット基礎・プランク基礎）に整理し、`Resources/videos/` の実動画をCopy Bundle Resourcesへ登録。
- 録画画面の先生動画と教師Poseオーバーレイ、セッション詳細のお手本動画を、選択メニューの `videoFileName` から解決するように変更。
- `session.json` に録画元メニューID・教師バージョン・お手本動画ファイル名を任意項目として追加（既存セッション互換を維持）。

## 2026-04-19

### 0015: MVP完了検証と安定化

- 動画再生中のPose同期オーバーレイ仕様に合わせてUIテスト（`testPoseSyncPlayback`）の期待値を更新し、旧仕様の静的Poseプレビュー期待による失敗を解消。
- 実機で `Home → TrainingMenuDetail → Recording → SessionDetail` の実録画導線を確認し、MVPの主要ユーザージャーニーが問題なく完遂できることを確認。

## 2026-04-14

### 0014: 撮影中フィードバック（効果音 + 振動）の追加

- 撮影中の通知責務を `RecordingFeedbackNotifier` として分離し、カウントダウン残り5〜1秒・録画開始・録画終了のタイミングで効果音+振動による通知を追加。
- 端末依存で効果音が聞こえにくい事象に対応するため、固定システムサウンドから `AVAudioPlayer` による生成トーン再生方式へ切り替え。

## 2026-03-18

### 0010: セッション再生最適化

- `pose.ndjson` の再生経路を、全件配列化から「時刻インデックス + オンデマンド読み込み」方式へ変更し、長尺セッションでの表示安定性を改善。
- `SessionDetailViewModel` に近傍フレーム先読みとサイズ上限制御付きキャッシュを追加し、再生同期時のメモリ増加を抑制。
- 実機回帰で見つかった起動遅延とお手本動画前半のカクつきに対し、起動時リソースコピーの非同期化/差分コピー化、および再生バッファ設定を追加。
- `PoseFinderTests` に長尺データ向けのインデックス生成・オンデマンド読み込み・改善率検証テストを追加。

## 2026-03-12

### 0009: MVP 完全化ステップ1

- `PoseFinderTests` / `PoseFinderUITests` を整備し、撮影完了遷移と Pose 同期表示の自動テストを追加。
- UI テスト用のシードデータ投入と `accessibilityIdentifier` ベースの判定を導入し、回帰確認を安定化。
- セッション詳細での Pose 同期オーバーレイ仕様を `docs/specs/ui.md` と `docs/specs/tech.md` に反映。
- `main` に fast-forward マージし、リモートへ反映済み。

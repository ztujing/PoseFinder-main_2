# IMPL-0014: 撮影中フィードバック（効果音 + 振動）の追加

- **Date**: 2026-04-14
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0014](docs/tasks/0014-20260414-recording-feedback-audio-haptics/plan.md)
- **PRs**: 未作成
- **Status**: Done

## 1. 実装サマリ（What Changed）

- 撮影時通知の責務を `RecordingFeedbackNotifier` として分離し、`ViewController` から呼び出す構成へ変更した。
- 通知イベントを「残り5/4/3/2/1秒」「録画開始」「録画終了」に限定して実装した。
- 通知方式は効果音 + 振動を採用し、通知失敗時でも録画フローを止めない非例外ベースの実装にした。
- 端末依存で効果音が聞こえにくい事象に対応するため、`SystemSoundID` 固定音から `AVAudioPlayer` で生成トーンを再生する方式へ切り替えた。
- `docs/specs/ui.md` に撮影通知仕様を追記した。

## 2. 仕様の確定内容（Finalized Specs）

- UI: 撮影待機中はカウントダウン残り5秒〜1秒で通知する。
- UI: 録画開始時と録画終了時に通知する。
- UI: 通知は効果音 + 振動で提供する。
- UI: 通知追加後も録画・保存・セッション詳細遷移の既存導線を維持する。

## 3. 計画との差分（Deviation from Plan）

- 通知実装は `ViewController` の既存状態遷移に最小差分で接続し、録画ロジックの大規模リファクタリングは行っていない。
- 手動確認を完了し、実機導線の確認結果を反映した。

## 4. テスト結果（Evidence）

- 自動ビルド: `xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -destination-timeout 5 -derivedDataPath /tmp/PoseFinderDerivedData build` を実行し、`BUILD SUCCEEDED` を確認した（Pods deployment target 警告のみ）。
- 手動確認: 実機で残り5〜1秒の通知、手動開始時の開始通知、録画終了通知、保存とセッション詳細遷移の回帰なしを確認した。
- 受入基準（DoD）の充足状況:
  - [x] 残り5秒〜1秒、開始、終了の通知仕様が実装されている
  - [x] 通知が1イベント1回で重複発火しない
  - [x] 通知失敗時でも録画フローが継続する
  - [x] `docs/specs/ui.md` が実装内容と一致している
  - [x] 実機または手動操作で主要導線を確認している

## 5. 運用ノート（Operational Notes）

- 通知は撮影画面内部の `RecordingFeedbackNotifier` に集約しているため、将来の通知ON/OFF設定追加時は同ヘルパーを起点に拡張できる。
- 端末状態（消音・ハードウェア制約）による体感差はあるため、実機での最終確認が必要。

## 6. 既知の課題 / 次の改善（Known Issues / Follow-ups）

- 実機での通知体感（音量、振動の認知しやすさ）を確認し、必要なら効果音IDや通知パターンを調整する。
- 通知ON/OFF設定、音声ガイド化は後続タスク候補とする。

## 7. 関連ドキュメント（Links）

- `docs/tasks/0014-20260414-recording-feedback-audio-haptics/plan.md`
- `docs/tasks/0014-20260414-recording-feedback-audio-haptics/tasks.md`
- `docs/specs/ui.md`
- `PoseFinder/UI/ViewController.swift`

## 8. 追記/正誤

- なし

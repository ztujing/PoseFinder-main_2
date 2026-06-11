# IMPL-0017: 撮影前カメラ位置合わせ導線

- **Date**: 2026-06-11
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0017](plan.md)
- **PRs**: 未作成
- **Status**: Partially Done

## 1. 実装サマリ（What Changed）

- 撮影画面表示直後に録画カウントダウンを自動開始せず、カメラ位置合わせ待機状態に入るようにした。
- 待機中は「カメラ位置を合わせてください」と「5秒後に開始」を表示し、ボタンタップで5秒カウントダウンを開始するようにした。
- 待機中の音量検知でも5秒カウントダウンを開始できるようにし、マイク許可直後の猶予、標準閾値、連続ヒット判定で誤開始を抑えるようにした。
- 初期カメラをインカメラに変更し、既存のカメラ切り替え操作は維持した。
- `docs/specs/product.md` / `docs/specs/ui.md` と `0016` の追記欄を、撮影前位置合わせ導線に合わせて更新した。

## 2. 仕様の確定内容（Finalized Specs）

- UI: 撮影画面表示直後は位置合わせ待機状態とし、ユーザー操作後に5秒カウントダウンへ進む。
- Camera: 初期表示はインカメラとし、既存の切り替え操作でバックカメラにも変更できる。
- Audio: 音声検知は直接録画開始ではなく、5秒カウントダウン開始のトリガーとして扱う。
- DB/API/セッション保存形式の変更はない。

## 3. 計画との差分（Deviation from Plan）

- 大きな差分はなし。
- 音声検知の実機確認は、確認できる環境がないため未完了として残した。

## 4. テスト結果（Evidence）

- `git diff --check`: 成功。
- `xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder -sdk iphonesimulator -destination generic/platform=iOS\ Simulator -destination-timeout 5 -derivedDataPath /tmp/PoseFinderDerivedData build`: 成功。
- 実機確認:
  - [x] 撮影画面表示直後にカウントダウンが始まらない
  - [x] インカメラで起動する
  - [x] タップで5秒カウントダウンが始まる
  - [ ] 音声検知で5秒カウントダウンが始まる
  - [ ] マイク許可直後や通常の環境音だけではカウントダウンが始まらない
  - [x] カウントダウン完了後に録画が開始する

## 5. 運用ノート（Operational Notes）

- 追加のフラグ、環境変数、DB マイグレーションはない。
- ロールバックする場合は、`ViewController` の位置合わせ待機状態追加と `VideoCapture` の初期カメラ変更を戻す。

## 6. 既知の課題 / 次の改善（Known Issues / Follow-ups）

- 音声検知で5秒カウントダウンが始まることを実機で確認する。
- マイク許可直後や通常環境音だけで誤開始しないことを実機で確認する。
- 音声検知が敏感すぎる、または反応しづらい場合は、閾値、猶予時間、連続ヒット数を別コミットで調整する。

## 7. 関連ドキュメント（Links）

- [PLAN-0017](plan.md)
- [TASKS-0017](tasks.md)
- [product.md](../../specs/product.md)
- [ui.md](../../specs/ui.md)

## 8. 追記/正誤

- なし

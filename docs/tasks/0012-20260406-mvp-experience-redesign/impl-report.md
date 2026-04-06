# IMPL-0012: MVP全体体験の再設計

- **Date**: 2026-04-06
- **Owner**: @tujing
- **Related PLAN**: [PLAN-0012](docs/tasks/0012-20260406-mvp-experience-redesign/plan.md)
- **PRs**: 未作成
- **Status**: Done

## 1. 実装サマリ（What Changed）

- MVPの成功体験を「撮影後すぐに、自分のフォームを動画 + Pose線で振り返れること」に再定義した。
- 初回キャリブレーション完了前でもホームへ到達できるようにし、撮影完了を妨げない導線へ戻した。
- 撮影待機UIでは、標準導線として「開始までの秒数」と「今すぐ開始」のみを前面表示するようにした。
- 音量自動開始、閾値スライダー、音量監視ステータス、体格補正詳細値はMVP標準導線から非表示にした。
- 体格補正ストア/キャッシュ/既定値適用の内部ロジックは維持し、未設定時も既定値 `1.00` で撮影可能な状態を保った。

## 2. 仕様の確定内容（Finalized Specs）

- UI: 初回ユーザーの最短ルートを `ホーム → メニュー詳細 → 撮影 → セッション詳細` とする。
- UI: 撮影画面の主CTAは「今すぐ開始」、カウントダウンは補助導線とする。
- UI: 音量自動開始と体格補正詳細はMVP標準導線では見せず、後続の詳細設定候補として扱う。
- Product: MVP成功体験を `docs/specs/product.md` に追記した。

## 3. 計画との差分（Deviation from Plan）

- `0011` の実装成果は削除せず、標準導線から非表示化・簡素化する方針にした。
- 初回キャリブレーションは必須から任意扱いへ変更した。
- 音量トリガーは内部実装を残したままMVP標準導線から外した。
- 「フォーム差分が分かる」体験はMVP後に回し、今回の実装では新規採点UIを増やしていない。

## 4. テスト結果（Evidence）

- 自動テスト/ビルド: `xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -destination-timeout 5 -derivedDataPath /tmp/PoseFinderDerivedData build` を実行したが、サンドボックス内では workspace 認識/CoreSimulator 権限で失敗した。
- 自動テスト/ビルド: 権限外で再実行したが、アプリ側コンパイル前に Pods の `nanopb` arm64 コンパイルで失敗したため、今回変更分のビルド完了までは確認できていない。
- 手動確認: 実機で、エラーなく撮影導線を確認できた。複雑な表示が減り、MVP体験としてシンプルになっていることを確認した。
- 受入基準（DoD）の充足状況:
  - [x] 初回キャリブレーションによるホームロックを解除
  - [x] 撮影待機UIの標準表示を「カウントダウン + 今すぐ開始」へ簡素化
  - [x] 音量自動開始関連UIをMVP標準導線から非表示化
  - [x] 体格補正未設定でも既定値で撮影可能な仕様に同期
  - [x] `docs/specs/product.md` / `docs/specs/ui.md` 更新
  - [x] 実機での主要導線確認
  - [ ] 自動ビルド確認（Pods の `nanopb` arm64 コンパイル失敗で未完了）

## 5. 運用ノート（Operational Notes）

- 既存ユーザーの `calibration.hasCompletedBodyCalibration` / `calibration.userProfile.v1` / `calibration.teacherCache.v1` は削除しない。
- `recording.autoStartEnabled` が保存済みでも、MVP標準導線では音量監視UIと音量監視処理を開始しない。
- 後続で詳細設定画面を追加する場合は、今回非表示化した自動開始/体格補正設定を再配置する。

## 6. 既知の課題 / 次の改善（Known Issues / Follow-ups）

- 開始トリガー状態管理と体格補正ロジックは引き続き `ViewController` に集中しているため、別Issueで責務分離する。
- 初回キャリブレーション画面は任意設定画面として再配置する。
- 音量自動開始はマイク権限・誤検知リスクを整理したうえでMVP後に再評価する。
- 先生別補正値や `teacherVersion` 更新検知の表示は、ユーザーに必要な文脈が固まってから詳細設定または診断表示へ移す。
- スプラッシュ画面が未実装のため、起動時の印象づくりと初期ロード状態表示を後続で検討する。
- 撮影前の準備時間は、10秒固定では短い可能性がある。ストップボタンを追加する場合は、準備時間を30〜60秒へ延ばすより「短いカウントダウン + 手動停止」の運用を優先して検討する。
- 離れて撮影する利用シーンでは、カウントダウン、撮影開始、撮影終了を画面だけで把握しづらいため、音によるフィードバックを追加する。
- 撮影完了後にセッション詳細へ自動遷移する挙動は維持しつつ、スマホを確認しに戻るまでの時間を考慮し、詳細画面の動画は自動再生ではなく手動再生へ変更するか検討する。
- セッション詳細のメタ情報はMVPの振り返り価値に直接寄与しにくいため、非表示化または折りたたみを検討する。
- セッション詳細の静的な Pose プレビューは、動画上の Pose 同期オーバーレイと機能が重複するため、削除または診断用表示への格下げを検討する。

## 7. 関連ドキュメント（Links）

- `docs/tasks/0012-20260406-mvp-experience-redesign/plan.md`
- `docs/tasks/0012-20260406-mvp-experience-redesign/tasks.md`
- `docs/specs/product.md`
- `docs/specs/ui.md`

## 8. 追記/正誤

- なし

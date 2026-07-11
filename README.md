# PoseFinder

PoseFinder は、筋力トレーニング中のフォームを客観的に記録・確認できる iOS アプリです。ユーザー本人のカメラ映像（Video）と姿勢推定結果（Pose）を同時に保存し、後から動画とPoseを同期して再生・振り返りできます。

## できること（MVP）

- トレーニングメニューを選んで撮影を開始し、録画・Pose検出・保存まで一連の流れで完結する
- 撮影後、セッション詳細で動画再生とPose同期オーバーレイを確認できる
- 撮影を中断した場合はセッションを保存せず、破棄されたことが明確にわかる

詳細な仕様は [`docs/specs/product.md`](docs/specs/product.md) を参照してください。

## セットアップ

```sh
pod install
open PoseFinder.xcworkspace
```

- iOS デプロイターゲット: iOS 15.0（`Podfile` 参照）
- Pose推定には Google ML Kit Pose Detection（CocoaPods）を利用

## ビルド / テスト

```sh
xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -destination-timeout 5 build

xcodebuild -workspace PoseFinder.xcworkspace -scheme PoseFinder \
  -sdk iphonesimulator -destination 'platform=iOS Simulator,name=<simulator name>' \
  test
```

## 技術スタック

- SwiftUI（段階的移行中）+ UIKit（撮影画面など既存資産）
- `AVFoundation` / `AVAssetWriter` / `AVPlayer` によるカメラ入力・録画・再生
- Google ML Kit Pose Detection によるリアルタイム姿勢推定
- ファイルベース保存（`session.json` + `pose.ndjson` + `video.mp4`）、DBは未導入

詳細は [`docs/specs/tech.md`](docs/specs/tech.md) を参照してください。

## ドキュメント運用

本リポジトリはドキュメント駆動開発を採用しており、[`AGENTS.md`](AGENTS.md) が運用規約の単一の出典（SSOT）です。タスクごとの計画・実装報告は `docs/tasks/`、プロジェクト全体の仕様は `docs/specs/` にまとまっています。

## 補足

本プロジェクトは Apple のサンプルコード「Detecting Human Body Poses in an Image」（PoseNetサンプル）をベースに、独自のトレーニング記録・振り返り機能を追加したものです。

// 目的: セッション詳細で動画再生を主役にしつつ、Pose同期表示と補助情報を整理して表示する。
// 入出力: `SessionDetailViewModel` の状態を表示する。
// 依存: AVKit, SessionDetailViewModel, PosePreviewView。
// 副作用: 再生の停止、タイムオブザーバの制御。

import AVKit
import SwiftUI

struct SessionDetailView: View {
    @StateObject private var viewModel: SessionDetailViewModel

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        return formatter
    }()

    init(session: RecordingSession) {
        _viewModel = StateObject(wrappedValue: SessionDetailViewModel(session: session))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if viewModel.isReloading && viewModel.session.video == nil && viewModel.posePreview == nil {
                    VStack(spacing: 16) {
                        ProgressView("最新データを読み込み中…")
                            .progressViewStyle(.circular)
                    }
                    .frame(maxWidth: .infinity)
                }

                summarySection
                referenceVideoSection
                videoSection
                poseFallbackSection
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .accessibilityIdentifier("session.detail.root")
        .navigationTitle("セッション詳細")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            viewModel.player?.pause()
            viewModel.referencePlayer?.pause()
            viewModel.stopTimeObserver()
        }
        .onAppear {
            viewModel.reloadSessionWithDelay()
            viewModel.startTimeObserverIfNeeded()
        }
    }

    // --- Sections ---

    @ViewBuilder
    private var summarySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("撮影日時")
                    .fontWeight(.semibold)
                Spacer()
                Text(dateFormatter.string(from: viewModel.session.createdAt))
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)
        }
    }

    @ViewBuilder
    private var referenceVideoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("お手本動画")
                .font(.title3)
                .fontWeight(.semibold)
            Text("撮影したメニューの基準フォームです。")
                .font(.footnote)
                .foregroundStyle(.secondary)

            if let player = viewModel.referencePlayer {
                VideoPlayer(player: player)
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .clipped()
                    .accessibilityIdentifier("session.detail.referenceVideoPlayer")

                Button {
                    player.play()
                } label: {
                    Label("お手本を再生", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("session.detail.referencePlayButton")
            } else {
                Text("このセッションのお手本動画が見つかりません。")
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var videoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("録画動画")
                .font(.title3)
                .fontWeight(.semibold)
            Text("自分の録画にPose線を重ねて振り返ります。")
                .font(.footnote)
                .foregroundStyle(.secondary)

            // 動画プレイヤと同期Poseを重ねて表示する。
            if let player = viewModel.player {
                GeometryReader { geometry in
                    ZStack {
                        VideoPlayer(player: player)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .accessibilityIdentifier("session.detail.videoPlayer")

                        if let frame = viewModel.currentPoseFrame {
                            PosePreviewView(
                                poseFrame: frame,
                                aspectRatioSize: viewModel.player?.currentItem?.presentationSize ?? viewModel.session.video?.size
                            )
                                .frame(width: geometry.size.width, height: geometry.size.height)
                                .allowsHitTesting(false)
                                .accessibilityIdentifier("session.detail.syncedPoseOverlay")
                        }
                    }
                }
                .frame(height: 240)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .clipped()

                Button {
                    player.play()
                } label: {
                    Label("録画を再生", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("session.detail.playButton")
            } else {
                Text("動画ファイルが見つかりません。")
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var poseFallbackSection: some View {
        if viewModel.player == nil {
            VStack(alignment: .leading, spacing: 12) {
                Text("Pose プレビュー")
                    .font(.title3)
                    .fontWeight(.semibold)

                // 動画が欠損している場合のみ、Pose確認の代替表示を出す。
                if let frame = viewModel.currentPoseFrame ?? viewModel.posePreview {
                    GeometryReader { geometry in
                        PosePreviewView(
                            poseFrame: frame,
                            aspectRatioSize: viewModel.player?.currentItem?.presentationSize ?? viewModel.session.video?.size
                        )
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .clipped()
                            .accessibilityIdentifier("session.detail.posePreview")
                    }
                    .frame(height: 240)

                    Text("動画が見つからないため、Poseの静止プレビューを表示しています。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else if let error = viewModel.errorMessage {
                    Text(error)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Pose データが見つかりません。")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

}

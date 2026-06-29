// 目的: トレーニングメニュー詳細と撮影開始導線を提供し、完了後に詳細へ遷移する。
// 入出力: 選択メニュー情報/撮影完了コールバック。
// 依存: RecordingSessionScreen, SessionDetailView。
// 副作用: 画面遷移（撮影→セッション詳細）。

import SwiftUI
import AVKit

struct TrainingMenuDetailView: View {
    @ObservedObject var viewModel: TrainingMenuDetailViewModel
    @State private var completedSession: RecordingSession?
    @State private var isShowingSessionDetail = false
    @State private var player = AVPlayer()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let videoURL = viewModel.videoURL() {
                    referenceVideoSection(videoURL: videoURL)
                }
                headerSection
                focusSection
                navigationSection
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
        }
        .background(
            sessionDetailLink
        )
        .navigationTitle(viewModel.menu.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("概要")
                .font(.title3)
                .fontWeight(.semibold)
            Text(viewModel.menu.description)
                .font(.body)
                .foregroundStyle(.primary)
        }
    }

    private func referenceVideoSection(videoURL: URL) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("お手本動画")
                .font(.title3)
                .fontWeight(.semibold)
            VideoPlayer(player: player)
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .clipped()
                .onAppear {
                    configureAndPlayVideo(from: videoURL)
                }
                .onDisappear {
                    player.pause()
                }
            Text("撮影前にフォームの流れを確認できます。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var focusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("チェックポイント")
                .font(.title3)
                .fontWeight(.semibold)
            ForEach(viewModel.menu.focusPoints, id: \.self) { point in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.accentColor)
                    Text(point)
                        .font(.body)
                        .foregroundStyle(.primary)
                }
            }
        }
    }

    private var navigationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("カメラ位置を合わせたあと、タップまたは大きめの声で5秒カウントダウンを開始します。")
                .font(.footnote)
                .foregroundStyle(.secondary)
            NavigationLink {
                RecordingSessionScreen(menuID: viewModel.menu.id,
                                       teacherVersion: viewModel.menu.teacherVersion,
                                       teacherVideoFileName: viewModel.menu.videoFileName) { session in
                    DispatchQueue.main.async {
                        handleRecordingCompleted(session)
                    }
                }
                    .navigationTitle("撮影")
                    .navigationBarTitleDisplayMode(.inline)
            } label: {
                Label("撮影を開始", systemImage: "camera.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("training.startRecording.button")
        }
    }

    private var sessionDetailLink: some View {
        Group {
            if let session = completedSession {
                NavigationLink(destination: SessionDetailView(session: session),
                               isActive: $isShowingSessionDetail) {
                    EmptyView()
                }
                .hidden()
            }
        }
    }

    private func handleRecordingCompleted(_ session: RecordingSession) {
        guard !isShowingSessionDetail else { return }
        completedSession = session
        isShowingSessionDetail = true
    }

    private func configureAndPlayVideo(from url: URL) {
        let currentURL = (player.currentItem?.asset as? AVURLAsset)?.url
        if currentURL != url {
            let item = AVPlayerItem(url: url)
            item.preferredForwardBufferDuration = 5
            player.replaceCurrentItem(with: item)
        }

        player.automaticallyWaitsToMinimizeStalling = true
        player.isMuted = true
        player.play()
    }
}

import SwiftUI
import UIKit

@main
struct PoseFinderApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            if CommandLine.arguments.contains("-UseLegacyUI") {
                LegacyRootView()
            } else {
                RootNavigationView()
            }
        }
    }
}

private struct RootNavigationView: View {
    @StateObject private var homeViewModel = HomeViewModel()
    private let uiTestMenu = TrainingMenu(
        id: "ui-test-training-menu-001",
        title: "UI Test Training",
        description: "UIテスト用の一時メニューです。",
        focusPoints: ["フォームを安定させる"],
        estimatedDurationMinutes: 1,
        videoFileName: nil
    )

    var body: some View {
        Group {
            if #available(iOS 16.0, *) {
                NavigationStack {
                    rootContent
                }
            } else {
                NavigationView {
                    rootContent
                }
                .navigationViewStyle(.stack)
            }
        }
    }

    @ViewBuilder
    private var rootContent: some View {
        if UITestSupport.shouldOpenSessionList {
            SessionListView(viewModel: SessionListViewModel())
        } else if UITestSupport.shouldOpenTrainingDetail {
            TrainingMenuDetailView(viewModel: TrainingMenuDetailViewModel(menu: uiTestMenu))
        } else {
            HomeView(viewModel: homeViewModel)
        }
    }
}

private struct CalibrationSetupView: View {
    @AppStorage(CalibrationStorageKeys.completionFlag) private var hasCompletedBodyCalibration = false
    @State private var inputValues = Array(repeating: "1.00", count: TeacherStudentRatioSnapshot.editableFields.count)
    @State private var errorMessage: String?
    @State private var infoMessage: String?
    private let store = UserCalibrationProfileStore()

    var body: some View {
        Form {
            Section {
                Text("最初に体格補正の基準値を登録します。保存が完了するとメニュー選択へ進めます。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("基準値入力（0.50〜1.50）") {
                ForEach(Array(TeacherStudentRatioSnapshot.editableFields.enumerated()), id: \.offset) { index, field in
                    HStack {
                        Text(field.title)
                        Spacer()
                        TextField("1.00", text: Binding(
                            get: { inputValues[index] },
                            set: { inputValues[index] = $0 }
                        ))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 110)
                    }
                }
            }

            Section {
                Button("保存してメニューへ進む") {
                    saveProfile()
                }
                .accessibilityIdentifier("calibration.save.button")

                Button("既定値に戻す", role: .cancel) {
                    inputValues = Array(repeating: "1.00", count: TeacherStudentRatioSnapshot.editableFields.count)
                    errorMessage = nil
                    infoMessage = "入力値を既定値に戻しました。"
                }
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            } else if let infoMessage {
                Section {
                    Text(infoMessage)
                        .foregroundStyle(.green)
                }
            }
        }
        .navigationTitle("初期キャリブレーション")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadExistingProfile()
        }
    }

    private func loadExistingProfile() {
        guard let profile = store.load() else { return }
        for (index, field) in TeacherStudentRatioSnapshot.editableFields.enumerated() {
            inputValues[index] = String(format: "%.2f", profile[keyPath: field.keyPath])
        }
    }

    private func saveProfile() {
        var snapshot = TeacherStudentRatioSnapshot.default
        for (index, field) in TeacherStudentRatioSnapshot.editableFields.enumerated() {
            let valueText = inputValues[index].trimmingCharacters(in: .whitespacesAndNewlines)
            guard let value = Double(valueText) else {
                errorMessage = "\(field.title)は数値で入力してください。"
                infoMessage = nil
                return
            }
            snapshot[keyPath: field.keyPath] = value
        }

        do {
            let validated = try snapshot.validated()
            guard store.save(validated) else {
                errorMessage = "キャリブレーション値の保存に失敗しました。"
                infoMessage = nil
                return
            }
            hasCompletedBodyCalibration = true
            errorMessage = nil
            infoMessage = "保存しました。メニュー画面へ遷移します。"
        } catch {
            errorMessage = error.localizedDescription
            infoMessage = nil
        }
    }
}

private struct LegacyRootView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController {
        let storyboard = UIStoryboard(name: "Main", bundle: .main)
        let viewController = storyboard.instantiateInitialViewController() ?? UIViewController()
        // -UseLegacyUI はメニュー選択導線を経由しないため recordingMenuID は未設定のままとなる
        // （先生動画解決・体格補正キャッシュのmenuID依存挙動を変えないため）。
        // 姿勢評価ルールだけは従来どおりスクワット向けを既定値として有効にする。
        if let viewController = viewController as? ViewController {
            viewController.usesLegacyDefaultPoseRule = true
        }
        return viewController
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        // No-op: legacy UIKit controller manages its own updates.
    }
}

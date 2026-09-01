/*
 See LICENSE folder for this sample’s licensing information.
 
 Abstract:
 The implementation of the application's view controller, responsible for coordinating
 the user interface, video feed, and PoseNet model.
 */

// 目的: 撮影画面の録画・Pose検出を管理し、セッション保存完了を通知する。
// 入出力: カメラ入力/ユーザー操作/録画完了通知。
// 依存: AVFoundation, MLKit, RecordingSessionManager, NotificationCenter。
// 副作用: ファイル保存、通知送信、録画状態の更新。

import AVFoundation
import AudioToolbox
import UIKit
import VideoToolbox
// 追加
import MLKitPoseDetection
import MLKitVision

extension CIImage {
    func toCGImage() -> CGImage? {
        let context = { CIContext(options: nil) }()
        return context.createCGImage(self, from: self.extent)
    }
}

// --- Body Ratio Persistence ---

enum CalibrationStorageKeys {
    static let completionFlag = "calibration.hasCompletedBodyCalibration"
    static let userProfile = "calibration.userProfile.v1"
    static let teacherCache = "calibration.teacherCache.v1"
}

struct TeacherStudentRatioFieldDefinition {
    let title: String
    let keyPath: WritableKeyPath<TeacherStudentRatioSnapshot, Double>
}

enum TeacherStudentRatioValidationError: LocalizedError {
    case invalidNumber(field: String)
    case outOfRange(field: String, min: Double, max: Double)

    var errorDescription: String? {
        switch self {
        case .invalidNumber(let field):
            return "\(field)は数値で入力してください。"
        case .outOfRange(let field, let min, let max):
            return "\(field)は\(String(format: "%.2f", min))〜\(String(format: "%.2f", max))の範囲で入力してください。"
        }
    }
}

struct TeacherStudentRatioSnapshot: Codable {
    static let minimumValue = 0.5
    static let maximumValue = 1.5
    static let `default` = TeacherStudentRatioSnapshot()
    static let editableFields: [TeacherStudentRatioFieldDefinition] = [
        TeacherStudentRatioFieldDefinition(title: "右肩", keyPath: \.originToRightShoulder),
        TeacherStudentRatioFieldDefinition(title: "右上腕", keyPath: \.rightShoulderToRightElbow),
        TeacherStudentRatioFieldDefinition(title: "右前腕", keyPath: \.rightElbowToRightWrist),
        TeacherStudentRatioFieldDefinition(title: "右腰", keyPath: \.originToRightHip),
        TeacherStudentRatioFieldDefinition(title: "右大腿", keyPath: \.rightHipToRightKnee),
        TeacherStudentRatioFieldDefinition(title: "右下腿", keyPath: \.rightKneeToRightAnkle),
        TeacherStudentRatioFieldDefinition(title: "右首", keyPath: \.midpointOfShouldersToRightEar),
        TeacherStudentRatioFieldDefinition(title: "左肩", keyPath: \.originToLeftShoulder),
        TeacherStudentRatioFieldDefinition(title: "左上腕", keyPath: \.leftShoulderToLeftElbow),
        TeacherStudentRatioFieldDefinition(title: "左前腕", keyPath: \.leftElbowToLeftWrist),
        TeacherStudentRatioFieldDefinition(title: "左腰", keyPath: \.originToLeftHip),
        TeacherStudentRatioFieldDefinition(title: "左大腿", keyPath: \.leftHipToLeftKnee),
        TeacherStudentRatioFieldDefinition(title: "左下腿", keyPath: \.leftKneeToLeftAnkle),
        TeacherStudentRatioFieldDefinition(title: "左首", keyPath: \.midpointOfShouldersToLeftEar)
    ]

    var originToRightShoulder: Double = 1.0
    var rightShoulderToRightElbow: Double = 1.0
    var rightElbowToRightWrist: Double = 1.0
    var originToRightHip: Double = 1.0
    var rightHipToRightKnee: Double = 1.0
    var rightKneeToRightAnkle: Double = 1.0
    var midpointOfShouldersToRightEar: Double = 1.0
    var originToLeftShoulder: Double = 1.0
    var leftShoulderToLeftElbow: Double = 1.0
    var leftElbowToLeftWrist: Double = 1.0
    var originToLeftHip: Double = 1.0
    var leftHipToLeftKnee: Double = 1.0
    var leftKneeToLeftAnkle: Double = 1.0
    var midpointOfShouldersToLeftEar: Double = 1.0

    func validated() throws -> TeacherStudentRatioSnapshot {
        for field in Self.editableFields {
            let value = self[keyPath: field.keyPath]
            guard value.isFinite else {
                throw TeacherStudentRatioValidationError.invalidNumber(field: field.title)
            }
            guard (Self.minimumValue...Self.maximumValue).contains(value) else {
                throw TeacherStudentRatioValidationError.outOfRange(field: field.title,
                                                                   min: Self.minimumValue,
                                                                   max: Self.maximumValue)
            }
        }
        return self
    }

    func normalized(by teacher: TeacherStudentRatioSnapshot) -> TeacherStudentRatioSnapshot {
        var resolved = TeacherStudentRatioSnapshot.default
        for field in Self.editableFields {
            let userValue = self[keyPath: field.keyPath]
            let teacherValue = teacher[keyPath: field.keyPath]
            let raw = teacherValue > 0 ? (userValue / teacherValue) : 1.0
            let clamped = max(Self.minimumValue, min(Self.maximumValue, raw))
            resolved[keyPath: field.keyPath] = clamped
        }
        return resolved
    }
}

final class TeacherStudentRatioStore {
    private let userDefaults: UserDefaults
    private let ratioStorageKey: String

    init(userDefaults: UserDefaults = .standard, ratioStorageKey: String = "pose.teacherStudentRatio.v1") {
        self.userDefaults = userDefaults
        self.ratioStorageKey = ratioStorageKey
    }

    func hasPersistedValue() -> Bool {
        userDefaults.data(forKey: ratioStorageKey) != nil
    }

    func load() -> TeacherStudentRatioSnapshot? {
        guard let data = userDefaults.data(forKey: ratioStorageKey) else {
            return nil
        }
        do {
            let snapshot = try JSONDecoder().decode(TeacherStudentRatioSnapshot.self, from: data)
            return try snapshot.validated()
        } catch {
            print("TeacherStudentRatio decode failed: \(error)")
            reset()
            return nil
        }
    }

    @discardableResult
    func save(_ snapshot: TeacherStudentRatioSnapshot) -> Bool {
        do {
            let validatedSnapshot = try snapshot.validated()
            let data = try JSONEncoder().encode(validatedSnapshot)
            userDefaults.set(data, forKey: ratioStorageKey)
            return true
        } catch {
            print("TeacherStudentRatio encode failed: \(error)")
            return false
        }
    }

    func reset() {
        userDefaults.removeObject(forKey: ratioStorageKey)
    }
}

final class UserCalibrationProfileStore {
    private let userDefaults: UserDefaults
    private let storageKey: String

    init(userDefaults: UserDefaults = .standard, storageKey: String = CalibrationStorageKeys.userProfile) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    func load() -> TeacherStudentRatioSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            let snapshot = try JSONDecoder().decode(TeacherStudentRatioSnapshot.self, from: data)
            return try snapshot.validated()
        } catch {
            print("UserCalibrationProfile decode failed: \(error)")
            userDefaults.removeObject(forKey: storageKey)
            return nil
        }
    }

    @discardableResult
    func save(_ snapshot: TeacherStudentRatioSnapshot) -> Bool {
        do {
            let validated = try snapshot.validated()
            let data = try JSONEncoder().encode(validated)
            userDefaults.set(data, forKey: storageKey)
            return true
        } catch {
            print("UserCalibrationProfile encode failed: \(error)")
            return false
        }
    }

    func hasValue() -> Bool {
        userDefaults.data(forKey: storageKey) != nil
    }
}

private struct MenuCalibrationRecord: Codable {
    let teacherVersion: Int
    let snapshot: TeacherStudentRatioSnapshot
    let updatedAt: Date
}

final class MenuCalibrationStore {
    private let userDefaults: UserDefaults
    private let storageKey: String

    init(userDefaults: UserDefaults = .standard, storageKey: String = CalibrationStorageKeys.teacherCache) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    func loadSnapshot(menuID: String, teacherVersion: Int) -> TeacherStudentRatioSnapshot? {
        guard let record = loadRecord(menuID: menuID) else {
            return nil
        }
        guard record.teacherVersion == teacherVersion else {
            return nil
        }
        return record.snapshot
    }

    func cachedTeacherVersion(menuID: String) -> Int? {
        loadAllRecords()[menuID]?.teacherVersion
    }

    private func loadRecord(menuID: String) -> MenuCalibrationRecord? {
        loadAllRecords()[menuID]
    }

    @discardableResult
    func save(snapshot: TeacherStudentRatioSnapshot, menuID: String, teacherVersion: Int) -> Bool {
        do {
            let validated = try snapshot.validated()
            var records = loadAllRecords()
            records[menuID] = MenuCalibrationRecord(teacherVersion: teacherVersion,
                                                    snapshot: validated,
                                                    updatedAt: Date())
            try persist(records: records)
            return true
        } catch {
            print("MenuCalibration save failed: \(error)")
            return false
        }
    }

    func remove(menuID: String) {
        var records = loadAllRecords()
        records.removeValue(forKey: menuID)
        try? persist(records: records)
    }

    func hasAnyCalibration() -> Bool {
        !loadAllRecords().isEmpty
    }

    private func loadAllRecords() -> [String: MenuCalibrationRecord] {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return [:]
        }
        do {
            return try JSONDecoder().decode([String: MenuCalibrationRecord].self, from: data)
        } catch {
            print("MenuCalibration decode failed: \(error)")
            userDefaults.removeObject(forKey: storageKey)
            return [:]
        }
    }

    private func persist(records: [String: MenuCalibrationRecord]) throws {
        let data = try JSONEncoder().encode(records)
        userDefaults.set(data, forKey: storageKey)
    }
}

private enum TeacherReferenceProfileProvider {
    static func snapshot(menuID: String, teacherVersion: Int) -> TeacherStudentRatioSnapshot {
        var base = TeacherStudentRatioSnapshot.default
        switch menuID {
        case "squat":
            base.originToRightHip = 1.08
            base.originToLeftHip = 1.08
            base.rightHipToRightKnee = 1.04
            base.leftHipToLeftKnee = 1.04
        case "deadlift":
            base.originToRightShoulder = 1.03
            base.originToLeftShoulder = 1.03
            base.rightShoulderToRightElbow = 1.05
            base.leftShoulderToLeftElbow = 1.05
        case "pushup":
            base.rightElbowToRightWrist = 1.06
            base.leftElbowToLeftWrist = 1.06
            base.originToRightShoulder = 0.98
            base.originToLeftShoulder = 0.98
        default:
            break
        }

        // 先生データ更新時に同一メニューでも別キャッシュ扱いにするため、
        // 参照値へ軽い係数を与えて version 依存性を持たせる。
        let versionScale = 1.0 + (Double(max(teacherVersion - 1, 0)) * 0.01)
        for field in TeacherStudentRatioSnapshot.editableFields {
            let scaled = base[keyPath: field.keyPath] * versionScale
            base[keyPath: field.keyPath] = max(TeacherStudentRatioSnapshot.minimumValue,
                                               min(TeacherStudentRatioSnapshot.maximumValue, scaled))
        }
        return base
    }
}

final class TeacherStudentRatio {
    // インスタンスを参照するためのプロパティ
    static let shared = TeacherStudentRatio()
    private let store: TeacherStudentRatioStore
    private(set) var hasPersistedValues = false
    
    // ここに変数を列挙するはじめは0を入れておいてよい。
    var originToRightShoulder = 1.0;
    var rightShoulderToRightElbow = 1.0;
    var rightElbowToRightWrist = 1.0;
    var originToRightHip = 1.0;
    var rightHipToRightKnee = 1.0;
    var rightKneeToRightAnkle = 1.0;
    var midpointOfShouldersToRightEar = 1.0;
    var originToLeftShoulder = 1.0;
    var leftShoulderToLeftElbow = 1.0;
    var leftElbowToLeftWrist = 1.0;
    var originToLeftHip = 1.0;
    var leftHipToLeftKnee = 1.0;
    var leftKneeToLeftAnkle = 1.0;
    var midpointOfShouldersToLeftEar = 1.0;
    
    
    // イニシャライズ
    init(store: TeacherStudentRatioStore = TeacherStudentRatioStore()) {
        self.store = store
        reloadPersistedValues()
    }

    // --- Snapshot Conversion ---

    private func apply(_ snapshot: TeacherStudentRatioSnapshot) {
        originToRightShoulder = snapshot.originToRightShoulder
        rightShoulderToRightElbow = snapshot.rightShoulderToRightElbow
        rightElbowToRightWrist = snapshot.rightElbowToRightWrist
        originToRightHip = snapshot.originToRightHip
        rightHipToRightKnee = snapshot.rightHipToRightKnee
        rightKneeToRightAnkle = snapshot.rightKneeToRightAnkle
        midpointOfShouldersToRightEar = snapshot.midpointOfShouldersToRightEar
        originToLeftShoulder = snapshot.originToLeftShoulder
        leftShoulderToLeftElbow = snapshot.leftShoulderToLeftElbow
        leftElbowToLeftWrist = snapshot.leftElbowToLeftWrist
        originToLeftHip = snapshot.originToLeftHip
        leftHipToLeftKnee = snapshot.leftHipToLeftKnee
        leftKneeToLeftAnkle = snapshot.leftKneeToLeftAnkle
        midpointOfShouldersToLeftEar = snapshot.midpointOfShouldersToLeftEar
    }

    func currentSnapshot() -> TeacherStudentRatioSnapshot {
        TeacherStudentRatioSnapshot(originToRightShoulder: originToRightShoulder,
                                    rightShoulderToRightElbow: rightShoulderToRightElbow,
                                    rightElbowToRightWrist: rightElbowToRightWrist,
                                    originToRightHip: originToRightHip,
                                    rightHipToRightKnee: rightHipToRightKnee,
                                    rightKneeToRightAnkle: rightKneeToRightAnkle,
                                    midpointOfShouldersToRightEar: midpointOfShouldersToRightEar,
                                    originToLeftShoulder: originToLeftShoulder,
                                    leftShoulderToLeftElbow: leftShoulderToLeftElbow,
                                    leftElbowToLeftWrist: leftElbowToLeftWrist,
                                    originToLeftHip: originToLeftHip,
                                    leftHipToLeftKnee: leftHipToLeftKnee,
                                    leftKneeToLeftAnkle: leftKneeToLeftAnkle,
                                    midpointOfShouldersToLeftEar: midpointOfShouldersToLeftEar)
    }

    // --- Public API ---

    /// 体格補正比率を `UserDefaults` に保存する。
    @discardableResult
    func persistCurrentValues() -> Bool {
        let didSave = store.save(currentSnapshot())
        hasPersistedValues = didSave
        return didSave
    }

    /// 体格補正比率を更新して保存する。
    /// - Parameter snapshot: 保存対象の体格補正比率。
    /// - Returns: 保存に成功した場合は `true`。
    @discardableResult
    func update(with snapshot: TeacherStudentRatioSnapshot) -> Bool {
        guard store.save(snapshot) else {
            return false
        }
        apply(snapshot)
        hasPersistedValues = true
        return true
    }

    /// 永続化された比率を再読込する。失敗時は現在値を維持する。
    func reloadPersistedValues() {
        guard let persisted = store.load() else {
            hasPersistedValues = false
            apply(.default)
            return
        }
        apply(persisted)
        hasPersistedValues = true
    }

    /// セッション向けにメモリ上の比率だけ差し替える（永続化はしない）。
    /// - Parameter snapshot: 適用対象の比率。
    func applyForSession(_ snapshot: TeacherStudentRatioSnapshot) {
        apply(snapshot)
    }

    /// 永続化された比率を削除し、メモリ上の値を既定値へ戻す。
    func resetToDefaults() {
        store.reset()
        hasPersistedValues = false
        apply(.default)
    }

    /// 体格補正比率のシングルトンを返す。
    /// - Returns: 現在の体格補正比率インスタンス。
    public static func getInstance() -> TeacherStudentRatio {
        return shared;
    }
    //    public func getScaledPoses(pose: Pose) -> Pose {
    //
    //    }
}

final class RecordingFeedbackNotifier {
    private enum ToneKind {
        case countdown
        case recordingStart
        case recordingEnd

        var frequency: Double {
            switch self {
            case .countdown:
                return 880
            case .recordingStart:
                return 1320
            case .recordingEnd:
                return 660
            }
        }

        var duration: Double {
            switch self {
            case .countdown:
                return 0.08
            case .recordingStart:
                return 0.14
            case .recordingEnd:
                return 0.2
            }
        }

        var fileName: String {
            switch self {
            case .countdown:
                return "recording-countdown-tone.wav"
            case .recordingStart:
                return "recording-start-tone.wav"
            case .recordingEnd:
                return "recording-end-tone.wav"
            }
        }
    }

    private var tonePlayers: [String: AVAudioPlayer] = [:]
    private var activeCountdownPlayers: [AVAudioPlayer] = []
    private var hasConfiguredAudioSession = false

    private var didNotifyRecordingStart = false
    private var didNotifyRecordingEnd = false
    private let countdownQueue = DispatchQueue(label: "posefinder.recording.feedback.countdown")
    private var countdownTimer: DispatchSourceTimer?
    private var scheduledCountdownSecond = 0

    func resetForNewCountdown() {
        stopCountdownNotifications()
        didNotifyRecordingStart = false
        didNotifyRecordingEnd = false
    }

    func startCountdownNotifications(totalSeconds: Int) {
        stopCountdownNotifications()
        configureAudioSessionIfNeeded()

        let startOffset = totalSeconds - 5
        guard startOffset >= 0 else { return }

        scheduleCountdownSounds(totalSeconds: totalSeconds)
        scheduledCountdownSecond = 5

        let timer = DispatchSource.makeTimerSource(queue: countdownQueue)
        timer.schedule(deadline: .now() + .seconds(startOffset),
                       repeating: .seconds(1),
                       leeway: .milliseconds(10))
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            guard self.scheduledCountdownSecond >= 1 else {
                self.stopCountdownNotifications()
                return
            }

            let second = self.scheduledCountdownSecond
            self.scheduledCountdownSecond -= 1
            DispatchQueue.main.async {
                if (1...5).contains(second) {
                    AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
                }
            }
        }
        countdownTimer = timer
        timer.resume()
    }

    func stopCountdownNotifications() {
        countdownTimer?.setEventHandler {}
        countdownTimer?.cancel()
        countdownTimer = nil
        scheduledCountdownSecond = 0
        activeCountdownPlayers.forEach { player in
            player.stop()
            player.currentTime = 0
        }
        activeCountdownPlayers.removeAll()
    }

    func notifyRecordingStartIfNeeded() {
        guard !didNotifyRecordingStart else { return }
        didNotifyRecordingStart = true
        play(kind: .recordingStart)
    }

    func notifyRecordingEndIfNeeded() {
        guard !didNotifyRecordingEnd else { return }
        didNotifyRecordingEnd = true
        play(kind: .recordingEnd)
    }

    private func play(kind: ToneKind) {
        configureAudioSessionIfNeeded()
        playTone(kind: kind)
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }

    private func scheduleCountdownSounds(totalSeconds: Int) {
        do {
            let toneURL = try makeToneFileIfNeeded(kind: .countdown)
            let players = try (0..<5).map { _ -> AVAudioPlayer in
                let player = try AVAudioPlayer(contentsOf: toneURL)
                player.volume = 1.0
                player.prepareToPlay()
                return player
            }

            guard let baseTime = players.first?.deviceCurrentTime else {
                return
            }
            let leadTime = 0.12
            for (index, second) in stride(from: 5, through: 1, by: -1).enumerated() {
                let delay = max(0.0, Double(totalSeconds - second))
                let scheduledTime = baseTime + leadTime + delay
                let player = players[index]
                player.currentTime = 0
                player.play(atTime: scheduledTime)
            }
            activeCountdownPlayers = players
        } catch {
            print("Recording feedback countdown scheduling failed: \(error)")
        }
    }

    private func configureAudioSessionIfNeeded() {
        guard !hasConfiguredAudioSession else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .mixWithOthers])
            try session.overrideOutputAudioPort(.speaker)
            try session.setActive(true)
            hasConfiguredAudioSession = true
        } catch {
            print("Recording feedback audio session setup failed: \(error)")
        }
    }

    private func playTone(kind: ToneKind) {
        if let player = tonePlayers[kind.fileName] {
            player.currentTime = 0
            player.play()
            return
        }

        do {
            let toneURL = try makeToneFileIfNeeded(kind: kind)
            let player = try AVAudioPlayer(contentsOf: toneURL)
            player.volume = 1.0
            player.prepareToPlay()
            tonePlayers[kind.fileName] = player
            player.play()
        } catch {
            print("Recording feedback tone setup failed: \(error)")
        }
    }

    private func makeToneFileIfNeeded(kind: ToneKind) throws -> URL {
        let fileURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(kind.fileName)
        if FileManager.default.fileExists(atPath: fileURL.path) {
            return fileURL
        }

        let sampleRate: Double = 44100
        let amplitude: Double = 0.45
        let sampleCount = Int(sampleRate * kind.duration)
        var pcmData = Data(capacity: sampleCount * MemoryLayout<Int16>.size)

        // 短い正弦波PCMを生成して、通知用のWAVデータを作る。
        for index in 0..<sampleCount {
            let time = Double(index) / sampleRate
            let sample = sin(2.0 * Double.pi * kind.frequency * time) * amplitude
            var intSample = Int16(max(-1.0, min(1.0, sample)) * Double(Int16.max))
            pcmData.append(Data(bytes: &intSample, count: MemoryLayout<Int16>.size))
        }

        let wavData = buildWavData(pcmData: pcmData, sampleRate: Int(sampleRate), channels: 1, bitsPerSample: 16)
        try wavData.write(to: fileURL, options: .atomic)
        return fileURL
    }

    private func buildWavData(pcmData: Data, sampleRate: Int, channels: Int, bitsPerSample: Int) -> Data {
        let byteRate = sampleRate * channels * bitsPerSample / 8
        let blockAlign = channels * bitsPerSample / 8
        let dataSize = pcmData.count
        let chunkSize = 36 + dataSize
        var data = Data()

        func appendString(_ value: String) {
            data.append(contentsOf: value.utf8)
        }

        func appendUInt32(_ value: UInt32) {
            var littleEndian = value.littleEndian
            data.append(Data(bytes: &littleEndian, count: MemoryLayout<UInt32>.size))
        }

        func appendUInt16(_ value: UInt16) {
            var littleEndian = value.littleEndian
            data.append(Data(bytes: &littleEndian, count: MemoryLayout<UInt16>.size))
        }

        appendString("RIFF")
        appendUInt32(UInt32(chunkSize))
        appendString("WAVE")
        appendString("fmt ")
        appendUInt32(16)
        appendUInt16(1)
        appendUInt16(UInt16(channels))
        appendUInt32(UInt32(sampleRate))
        appendUInt32(UInt32(byteRate))
        appendUInt16(UInt16(blockAlign))
        appendUInt16(UInt16(bitsPerSample))
        appendString("data")
        appendUInt32(UInt32(dataSize))
        data.append(pcmData)

        return data
    }
}

class ViewController: UIViewController {
    private enum RecordingState {
        case idle
        case setup
        case countdown
        case recording
        case stopping
        case completed
        case cancelled
    }

    private enum StartTriggerSource {
        case countdown
        case manual
        case audioThreshold
    }

    /// The view the controller uses to visualize the detected poses.
    @IBOutlet private var videoPreviewImageView: PoseImageView!
    @IBOutlet private var moviePreviewImageView: PoseImageView!
    @IBOutlet private var movieScaledPreviewImageView: PoseImageView!
    
    @IBOutlet weak var ScoreLabel: UILabel!
    private let legacyJointRenderingUserDefaultsKey = "pose.useLegacyJointRendering"
    private let autoStartEnabledUserDefaultsKey = "recording.autoStartEnabled"
    private let autoStartThresholdUserDefaultsKey = "recording.autoStartThreshold"
    private let videoCapture = VideoCapture()
    private let menuCalibrationStore = MenuCalibrationStore()
    private let userCalibrationProfileStore = UserCalibrationProfileStore()
    
    //    private var videoPoseNet: PoseNet!
    //    private var moviePoseNet: PoseNet!
    
    // 変更
    private var videoPoseDetector: PoseDetector!
    private var moviePoseDetector: PoseDetector!
    
    /// The frame the PoseNet model is currently making pose predictions from.
    private var videoCurrentFrame: CGImage?
    private var movieCurrentFrame: CGImage?
    
    /// The algorithm the controller uses to extract poses from the current frame.
    private var algorithm: Algorithm = .single
    
    /// The set of parameters passed to the pose builder when detecting poses.
    private var poseBuilderConfiguration = PoseBuilderConfiguration()
    
    private var popOverPresentationManager: PopOverPresentationManager?

    private var playerLayer:AVPlayerLayer!
    private var player:AVPlayer!
    @IBOutlet weak var playerView: PlayerView!

    private let recordingSessionManager = RecordingSessionManager()
    private var isRecordingSessionActive = false
    private var hasRequestedSessionCancellation = false
    private var recordingState: RecordingState = .idle
    private var shouldMarkSessionIncomplete = false

    private let startCountdownLabel = UILabel()
    private let manualStartButton = UIButton(type: .system)
    private let autoStartToggleLabel = UILabel()
    private let autoStartSwitch = UISwitch()
    private let autoStartThresholdSlider = UISlider()
    private let autoStartThresholdLabel = UILabel()
    private let autoStartStatusLabel = UILabel()
    private let bodyRatioConfigureButton = UIButton(type: .system)
    private let bodyRatioStatusLabel = UILabel()
    private let startHintLabel = UILabel()
    private var startCountdownTimer: Timer?
    private var autoStartTimeoutTimer: Timer?
    private var audioMeterTimer: Timer?
    private var audioMeterRecorder: AVAudioRecorder?
    private var audioStartArmedAt: Date?
    private var audioStartConsecutiveHitCount = 0
    private let recordingFeedbackNotifier = RecordingFeedbackNotifier()
    private var countdownEndTime: Date?
    private var remainingCountdownSeconds = 0
    private var hasStartedByTrigger = false
    private var hasAutoStartTimedOut = false
    private let startCountdownDurationSeconds = 5
    private let autoStartTimeoutSeconds = 8
    private let defaultAutoStartThreshold: Float = 0.35
    private let defaultHiddenAudioStartThreshold: Float = 0.60
    private let audioStartArmingDelaySeconds: TimeInterval = 1.5
    private let audioStartRequiredConsecutiveHits = 3
    private let showsAdvancedStartControls = false
    private var isAudioStartEnabled: Bool {
        showsAdvancedStartControls ? autoStartSwitch.isOn : true
    }
    private var effectiveAudioStartThreshold: Float {
        showsAdvancedStartControls ? autoStartThresholdSlider.value : defaultHiddenAudioStartThreshold
    }
    private var lastScoredStudentPose: Pose?
    private let teacherStudentRatio = TeacherStudentRatio.getInstance()
    private enum RatioResolutionSource {
        case cache
        case calculatedNow
        case recalculatedByTeacherVersionUpdate
        case fallbackToUserProfile
        case fallbackToDefault
    }
    private var lastRatioResolutionSource: RatioResolutionSource = .fallbackToDefault
    private var currentResolvedRatioSnapshot: TeacherStudentRatioSnapshot = .default
    var recordingMenuID: String?
    var recordingTeacherVersion: Int = 1
    var recordingTeacherVideoFileName: String?
    /// `recordingMenuID` に対応する姿勢評価ルール。`resolvePoseRuleForCurrentMenu()` で1回だけ解決する。
    var recordingPoseRule: ExerciseRule?
    /// `-UseLegacyUI` のようにメニュー選択導線を経由せず `recordingMenuID` が未設定の場合に、
    /// 姿勢評価ルールのみスクワット向けを既定値として使うかどうか。
    /// 先生動画解決・体格補正キャッシュ等、`recordingMenuID` に依存する他の挙動には影響しない。
    var usesLegacyDefaultPoseRule = false
    
    //teacherScaledPoseプロパティを追加
    var teacherPose: Pose = Pose()
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // For convenience, the idle timer is disabled to prevent the screen from locking.
        UIApplication.shared.isIdleTimerDisabled = true
        
        //      do {
        //          videoPoseNet = try PoseNet(type: "video")
        //          moviePoseNet = try PoseNet(type: "movie")
        //
        //      } catch {
        //        fatalError("Failed to load model. \(error.localizedDescription)")
        //      }
        
        //      videoPoseNet.delegate = self
        //      moviePoseNet.delegate = self
        
        // 追加
        setupPoseDetectors()
        videoPreviewImageView.useLegacyJointRendering = UserDefaults.standard.bool(forKey: legacyJointRenderingUserDefaultsKey)
        moviePreviewImageView.useLegacyJointRendering = UserDefaults.standard.bool(forKey: legacyJointRenderingUserDefaultsKey)
        configureScoreLabelAppearance()
        showPendingScoreLabel(subtitle: "姿勢を読み取り中")
        configureStartTriggerUI()
        loadAutoStartSettings()
        applyResolvedRatioForCurrentMenu()
        resolvePoseRuleForCurrentMenu()
        syncCalibrationCompletionFlag()
        setupAndBeginCapturingVideoFrames()
        setupAndBeginCapturingMovieFrames()
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(handleRecordingSessionCancelRequest),
                                               name: .recordingSessionShouldCancel,
                                               object: nil)
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(handleAppWillResignActive),
                                               name: UIApplication.willResignActiveNotification,
                                               object: nil)
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(handleAppWillTerminate),
                                               name: UIApplication.willTerminateNotification,
                                               object: nil)
    }

    deinit {
        stopAutoStartMonitoring()
        NotificationCenter.default.removeObserver(self)
    }
    
    //追加　Viewのサイズを揃える
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        
        videoPreviewImageView.frame = view.bounds
        movieScaledPreviewImageView.frame = view.bounds
        layoutScoreLabel()
        layoutStartTriggerUI()
    }
    
    // 追加
    private func setupPoseDetectors(){
        let options = PoseDetectorOptions()
        options.detectorMode = .stream
        
        videoPoseDetector = PoseDetector.poseDetector(options: options)
        moviePoseDetector = PoseDetector.poseDetector(options: options)
        
    }
    
    private func setupAndBeginCapturingMovieFrames() {
        NotificationCenter.default.removeObserver(self, name: .AVPlayerItemDidPlayToEndTime, object: nil)
        guard let teacherVideoURL = resolveRecordingTeacherVideoURL() else {
            print("Teacher video URL missing for menuID=\(recordingMenuID ?? "nil") fileName=\(recordingTeacherVideoFileName ?? "nil")")
            return
        }
        let asset = AVAsset(url: teacherVideoURL)
        let composition = AVVideoComposition(asset: asset, applyingCIFiltersWithHandler: { [self] request in
            //          print("test")
            //          let source = request.sourceImage.clampedToExtent()
            
            let source = request.sourceImage
            guard let cgImage = source.toCGImage() else {
                return
            }
            // CGImage to UIImage
            let uiImage = UIImage(cgImage: cgImage)
            
            //            moviePreviewImageView.image = uiImage
            
            defer {
                request.finish(with: request.sourceImage, context: nil)
            }
            
            guard self.movieCurrentFrame == nil else {
                return
            }
            
            //コマ落ちしても良い
            
            self.movieCurrentFrame = cgImage
            
            
            // UIImage to VisionImage
            let visionImage = VisionImage(image: uiImage)
            
            // ポーズ検出処理
            self.moviePoseDetector.process(visionImage) {detectedPoses, error in
                guard error == nil else {
                    self.movieCurrentFrame = nil
                    // Error.
                    return
                }
                guard let poses = detectedPoses, !poses.isEmpty else {
                    self.movieCurrentFrame = nil
                    // No pose detected.
                    return
                }
                guard let currentFrame = self.movieCurrentFrame else {
                    return
                }
                let pose = poses[0]
                // 3. PoseBuilderV2 を初期化して、内部の Pose オブジェクトを構築する
                let builder = PoseBuilderV2(mlKitPose: pose, configuration: self.poseBuilderConfiguration)
                
                // 先生のポーズ
                
                self.teacherPose = builder.pose
                
                // moviePreviewImageView.show の呼び出しを修正
                self.moviePreviewImageView.show(scaledPose: self.teacherPose, studentPose: self.teacherPose, on: currentFrame, isFrameDraw: true)
                
                self.movieCurrentFrame = nil
            }
        }
                                             
        )
        let playerItem = AVPlayerItem(asset: asset)
        playerItem.videoComposition = composition

        NotificationCenter.default.addObserver(self,
                                               selector: #selector(handlePlaybackDidFinish(_:)),
                                               name: .AVPlayerItemDidPlayToEndTime,
                                               object: playerItem)
        
        self.player = AVPlayer(playerItem: playerItem)
        
        self.playerLayer = AVPlayerLayer(player: player)
        // 表示モードの設定
        playerLayer.videoGravity = AVLayerVideoGravity.resizeAspect
        playerLayer.contentsScale = UIScreen.main.scale
        
        self.playerView.playerLayer = self.playerLayer
        self.playerView.layer.insertSublayer(playerLayer, at: 0)

        self.player.pause()
        enterCameraSetupMode()



    }

    private func resolveRecordingTeacherVideoURL() -> URL? {
        let resolvedFileName = recordingTeacherVideoFileName ?? defaultTeacherVideoFileName(for: recordingMenuID)
        guard let fileName = resolvedFileName else {
            return Bundle.main.url(forResource: "traning", withExtension: "mp4")
        }

        if let url = TrainingMenuRepository().resolveVideoURL(for: fileName) {
            return url
        }

        return Bundle.main.url(forResource: "traning", withExtension: "mp4")
    }

    private func defaultTeacherVideoFileName(for menuID: String?) -> String? {
        switch menuID {
        case "squat":
            return "squat.mp4"
        case "plank":
            return "plank.mp4"
        default:
            return nil
        }
    }

    private func startRecordingSession() {
        guard !isRecordingSessionActive else { return }
        do {
            try recordingSessionManager.start(cameraPosition: videoCapture.cameraPostion,
                                              preset: videoCapture.captureSession.sessionPreset,
                                              menuID: recordingMenuID,
                                              teacherVersion: recordingTeacherVersion,
                                              teacherVideoFileName: recordingTeacherVideoFileName)
            isRecordingSessionActive = true
            hasRequestedSessionCancellation = false
            recordingState = .recording
            shouldMarkSessionIncomplete = false
        } catch {
            print("Recording session start failed: \(error)")
        }
    }

    private func stopRecordingSession() {
        guard isRecordingSessionActive else { return }
        isRecordingSessionActive = false
        let markIncomplete = shouldMarkSessionIncomplete
        recordingSessionManager.stop { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let directoryURL):
                    // 完了/中断の種別に応じて状態更新と通知を行う。
                    if markIncomplete {
                        self.recreateIncompleteMarker(at: directoryURL)
                        self.recordingState = .cancelled
                    } else {
                        self.recordingState = .completed
                        let userInfo: [AnyHashable: Any] = [
                            RecordingSessionNotificationUserInfoKey.directoryURL: directoryURL
                        ]
                        NotificationCenter.default.post(
                            name: .recordingSessionDidComplete,
                            object: nil,
                            userInfo: userInfo
                        )
                    }
                    print("Saved to: \(directoryURL.path)")
                case .failure(let error):
                    print("Recording session stop failed: \(error)")
                }
                self.shouldMarkSessionIncomplete = false
            }
        }
    }

    @objc private func handlePlaybackDidFinish(_ notification: Notification) {
        recordingFeedbackNotifier.stopCountdownNotifications()
        recordingFeedbackNotifier.notifyRecordingEndIfNeeded()
        stopAutoStartMonitoring()
        startCountdownTimer?.invalidate()
        startCountdownTimer = nil
        countdownEndTime = nil
        recordingState = .stopping
        shouldMarkSessionIncomplete = false
        stopRecordingSession()
    }

    @objc private func handleRecordingSessionCancelRequest(_ notification: Notification) {
        guard !hasRequestedSessionCancellation else { return }
        hasRequestedSessionCancellation = true
        isRecordingSessionActive = false
        recordingFeedbackNotifier.stopCountdownNotifications()
        stopAutoStartMonitoring()
        startCountdownTimer?.invalidate()
        startCountdownTimer = nil
        countdownEndTime = nil
        recordingSessionManager.cancel()
        player?.pause()
        shouldMarkSessionIncomplete = false
        recordingState = .cancelled
    }
    private func setupAndBeginCapturingVideoFrames() {
        videoCapture.setUpAVCapture { error in
            if let error = error {
                print("Failed to setup camera with error \(error)")
                return
            }

            self.videoCapture.delegate = self
            self.videoCapture.sampleBufferDelegate = self

            self.videoCapture.startCapturing()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        recordingFeedbackNotifier.stopCountdownNotifications()
        stopAutoStartMonitoring()
        startCountdownTimer?.invalidate()
        startCountdownTimer = nil
        countdownEndTime = nil
        if isRecordingSessionActive && !hasRequestedSessionCancellation && recordingState == .recording {
            stopRecordingSession()
        }
        NotificationCenter.default.removeObserver(self, name: .AVPlayerItemDidPlayToEndTime, object: nil)
        videoCapture.stopCapturing {
            super.viewWillDisappear(animated)
        }
    }
    
    override func viewWillTransition(to size: CGSize,
                                     with coordinator: UIViewControllerTransitionCoordinator) {
        // Reinitilize the camera to update its output stream with the new orientation.
        setupAndBeginCapturingVideoFrames()
    }
    
    @IBAction func onCameraButtonTapped(_ sender: Any) {
        videoCapture.flipCamera { error in
            if let error = error {
                print("Failed to flip camera with error \(error)")
            }
        }
    }
    
    @IBAction func onAlgorithmSegmentValueChanged(_ sender: UISegmentedControl) {
        guard let selectedAlgorithm = Algorithm(
            rawValue: sender.selectedSegmentIndex) else {
            return
        }
        
        algorithm = selectedAlgorithm
    }

    @objc private func handleManualStartButtonTapped() {
        switch recordingState {
        case .setup:
            beginStartCountdown()
        case .countdown:
            beginRecordingFromTrigger(.manual)
        default:
            break
        }
    }
}

// MARK: - App Lifecycle handling

extension ViewController {
    @objc private func handleAppWillResignActive(_ notification: Notification) {
        if recordingState == .recording {
            shouldMarkSessionIncomplete = true
        }
    }

    @objc private func handleAppWillTerminate(_ notification: Notification) {
        if recordingState == .recording {
            shouldMarkSessionIncomplete = true
        }
    }

    private func recreateIncompleteMarker(at directoryURL: URL) {
        let markerURL = directoryURL.appendingPathComponent(RecordingSession.incompleteMarkerFilename)
        if !FileManager.default.fileExists(atPath: markerURL.path) {
            FileManager.default.createFile(atPath: markerURL.path, contents: nil, attributes: nil)
        }
    }
}

// MARK: - Navigation

extension ViewController {
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard let uiNavigationController = segue.destination as? UINavigationController else {
            return
        }
        guard let configurationViewController = uiNavigationController.viewControllers.first
                as? ConfigurationViewController else {
            return
        }
        
        configurationViewController.configuration = poseBuilderConfiguration
        configurationViewController.algorithm = algorithm
        configurationViewController.delegate = self
        
        popOverPresentationManager = PopOverPresentationManager(presenting: self,
                                                                presented: uiNavigationController)
        segue.destination.modalPresentationStyle = .custom
        segue.destination.transitioningDelegate = popOverPresentationManager
    }
}

// MARK: - ConfigurationViewControllerDelegate

extension ViewController: ConfigurationViewControllerDelegate {
    func configurationViewController(_ viewController: ConfigurationViewController,
                                     didUpdateConfiguration configuration: PoseBuilderConfiguration) {
        poseBuilderConfiguration = configuration
    }
    
    func configurationViewController(_ viewController: ConfigurationViewController,
                                     didUpdateAlgorithm algorithm: Algorithm) {
        self.algorithm = algorithm
    }
}

// MARK: - VideoCaptureDelegate

extension ViewController: VideoCaptureDelegate {
    func videoCapture(_ videoCapture: VideoCapture, didCaptureFrame capturedImage: CGImage?, timestamp: CMTime) {

        guard let image = capturedImage else {
            fatalError("Captured image is null")
        }

        let frameSize = CGSize(width: image.width, height: image.height)
        let frameTimestamp = timestamp

        //CGImage to UIImage
        let uiImage = UIImage(cgImage: image)

        self.videoPreviewImageView.image = uiImage

        
        guard videoCurrentFrame == nil else {
            return
        }
        
        self.videoCurrentFrame = image
        
        //UIImage to VisionImage
        let visionImage = VisionImage(image: uiImage)

        // ポーズ検出処理
        videoPoseDetector.process(visionImage) { detectedPoses, error in
            guard error == nil else {
                self.videoCurrentFrame = nil
                // Error.
                print("error in video")
                return
            }
            guard let currentFrame = self.videoCurrentFrame else {
                return
            }
            guard let poses = detectedPoses, !poses.isEmpty else {
                self.videoCurrentFrame = nil
                // No pose detected.
                print("no pose in video")
                return
            }
            
            // Success. Get pose landmarks here.
            let sourcePose = poses[0]
            // 3. PoseBuilderV2 を初期化して、内部の Pose オブジェクトを構築する
            let builder = PoseBuilderV2(mlKitPose: sourcePose, configuration: self.poseBuilderConfiguration)
            
            let studentPose = builder.pose
            
            let scaledPoseHelper = ScaledPoseHelper(teacherPose: self.teacherPose, studentPose: studentPose, exerciseRule: self.recordingPoseRule)
            var (teacherScaledPose,scoredStudentPose) = scaledPoseHelper.getScaledPose()

            if self.isRecordingSessionActive {
                self.recordingSessionManager.appendPose(scoredStudentPose,
                                                        timestamp: frameTimestamp,
                                                        imageSize: frameSize)
            }


            //ここまでポーズ
            teacherScaledPose.confidence = self.teacherPose.confidence
            
            
            
            
            //print(poses)
            //            movieScaledPreviewImageView.show(poses: [teacherScaledPose], on: currentFrame, isFrameDraw: false)
            
            //座標データ？
            self.videoPreviewImageView.show(scaledPose: teacherScaledPose, studentPose: scoredStudentPose, on: currentFrame, isFrameDraw: true)
            self.lastScoredStudentPose = scoredStudentPose
            self.updateScoreLabel(with: scoredStudentPose)
            
            self.videoCurrentFrame = nil
        }
        
    }
}

extension ViewController: VideoCaptureSampleBufferDelegate {
    func videoCapture(_ videoCapture: VideoCapture, didOutput sampleBuffer: CMSampleBuffer) {
        guard isRecordingSessionActive else { return }
        recordingSessionManager.appendVideo(sampleBuffer: sampleBuffer)
    }
}

// MARK: - PoseNetDelegate

extension ViewController: PoseNetDelegate {
    func poseNet(_ poseNet: PoseNet, didPredict predictions: PoseNetOutput) {
        if (poseNet.type == "video"){
            
            defer {
                // Release `currentFrame` when exiting this method.
                self.videoCurrentFrame = nil
            }
            
            guard let currentFrame = videoCurrentFrame else {
                return
            }
            
            let poseBuilder = PoseBuilder(output: predictions,
                                          configuration: poseBuilderConfiguration,
                                          inputImage: currentFrame)
            
            
            let poses = algorithm == .single
            ? [poseBuilder.pose]
            : poseBuilder.poses
            //            print("student:",poses)
            
            if(poses.count==0){
                return
            }
            
            let studentPose = poses[0]
            
            let scaledPoseHelper = ScaledPoseHelper(teacherPose: self.teacherPose, studentPose: studentPose, exerciseRule: self.recordingPoseRule)
            var (teacherScaledPose,scoredStudentPose) = scaledPoseHelper.getScaledPose()
            
            
            //ここまでポーズ
            teacherScaledPose.confidence = self.teacherPose.confidence
            
            
            
            
            //print(poses)
            //            movieScaledPreviewImageView.show(poses: [teacherScaledPose], on: currentFrame, isFrameDraw: false)
            
            //座標データ？
            videoPreviewImageView.show(scaledPose: teacherScaledPose, studentPose: scoredStudentPose, on: currentFrame, isFrameDraw: true)
            lastScoredStudentPose = scoredStudentPose
            updateScoreLabel(with: scoredStudentPose)
            
            
        }else{
            
            defer {
                // Release `currentFrame` when exiting this method.
                self.movieCurrentFrame = nil
            }
            
            guard let currentFrame = movieCurrentFrame else {
                return
            }
            
            let poseBuilder = PoseBuilder(output: predictions,
                                          configuration: poseBuilderConfiguration,
                                          inputImage: currentFrame)
            
            
            let poses = algorithm == .single
            ? [poseBuilder.pose]
            : poseBuilder.poses
            
            //            print("teacher:",poses)
            //ここに入れる
            // 先生のポーズ
            if let firstPose = poses.first {
                self.teacherPose = firstPose
                
                // moviePreviewImageView.show の呼び出しを修正
                moviePreviewImageView.show(scaledPose: firstPose, studentPose: firstPose, on: currentFrame, isFrameDraw: true)
            } else {
                print("No pose available for moviePreviewImageView")
            }
            
        }
    }
}

private extension ViewController {
    func configureStartTriggerUI() {
        startCountdownLabel.textAlignment = .center
        startCountdownLabel.textColor = .white
        startCountdownLabel.font = .monospacedDigitSystemFont(ofSize: 28, weight: .bold)
        startCountdownLabel.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        startCountdownLabel.layer.cornerRadius = 10
        startCountdownLabel.layer.masksToBounds = true
        startCountdownLabel.adjustsFontSizeToFitWidth = true
        startCountdownLabel.minimumScaleFactor = 0.75
        startCountdownLabel.isHidden = true
        view.addSubview(startCountdownLabel)

        manualStartButton.setTitle("5秒後に開始", for: .normal)
        manualStartButton.titleLabel?.font = .systemFont(ofSize: 16, weight: .bold)
        manualStartButton.setTitleColor(.white, for: .normal)
        manualStartButton.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.9)
        manualStartButton.layer.cornerRadius = 10
        manualStartButton.layer.masksToBounds = true
        manualStartButton.isHidden = true
        manualStartButton.addTarget(self, action: #selector(handleManualStartButtonTapped), for: .touchUpInside)
        view.addSubview(manualStartButton)

        startHintLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        startHintLabel.textColor = UIColor.white.withAlphaComponent(0.95)
        startHintLabel.textAlignment = .center
        startHintLabel.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        startHintLabel.layer.cornerRadius = 8
        startHintLabel.layer.masksToBounds = true
        startHintLabel.text = "タップか声で開始します"
        startHintLabel.isHidden = true
        view.addSubview(startHintLabel)

        autoStartToggleLabel.text = "自動開始"
        autoStartToggleLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        autoStartToggleLabel.textColor = .white
        autoStartToggleLabel.backgroundColor = UIColor.clear
        autoStartToggleLabel.isHidden = true
        view.addSubview(autoStartToggleLabel)

        autoStartSwitch.onTintColor = UIColor.systemGreen
        autoStartSwitch.isHidden = true
        autoStartSwitch.addTarget(self, action: #selector(handleAutoStartSwitchChanged), for: .valueChanged)
        view.addSubview(autoStartSwitch)

        autoStartThresholdSlider.minimumValue = 0.05
        autoStartThresholdSlider.maximumValue = 1.0
        autoStartThresholdSlider.isContinuous = true
        autoStartThresholdSlider.isHidden = true
        autoStartThresholdSlider.addTarget(self, action: #selector(handleAutoStartThresholdChanged), for: .valueChanged)
        view.addSubview(autoStartThresholdSlider)

        autoStartThresholdLabel.font = .systemFont(ofSize: 12, weight: .medium)
        autoStartThresholdLabel.textColor = UIColor.white.withAlphaComponent(0.9)
        autoStartThresholdLabel.isHidden = true
        view.addSubview(autoStartThresholdLabel)

        autoStartStatusLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        autoStartStatusLabel.textColor = UIColor.white.withAlphaComponent(0.9)
        autoStartStatusLabel.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        autoStartStatusLabel.layer.cornerRadius = 8
        autoStartStatusLabel.layer.masksToBounds = true
        autoStartStatusLabel.textAlignment = .center
        autoStartStatusLabel.numberOfLines = 1
        autoStartStatusLabel.adjustsFontSizeToFitWidth = true
        autoStartStatusLabel.minimumScaleFactor = 0.8
        autoStartStatusLabel.isHidden = true
        view.addSubview(autoStartStatusLabel)

        bodyRatioConfigureButton.setTitle("体格補正を設定", for: .normal)
        bodyRatioConfigureButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        bodyRatioConfigureButton.setTitleColor(.white, for: .normal)
        bodyRatioConfigureButton.backgroundColor = UIColor.systemTeal.withAlphaComponent(0.9)
        bodyRatioConfigureButton.layer.cornerRadius = 10
        bodyRatioConfigureButton.layer.masksToBounds = true
        bodyRatioConfigureButton.isHidden = true
        view.addSubview(bodyRatioConfigureButton)

        bodyRatioStatusLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        bodyRatioStatusLabel.textColor = UIColor.white.withAlphaComponent(0.92)
        bodyRatioStatusLabel.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        bodyRatioStatusLabel.layer.cornerRadius = 8
        bodyRatioStatusLabel.layer.masksToBounds = true
        bodyRatioStatusLabel.textAlignment = .center
        bodyRatioStatusLabel.numberOfLines = 2
        bodyRatioStatusLabel.isHidden = true
        view.addSubview(bodyRatioStatusLabel)
    }

    func layoutStartTriggerUI() {
        let labelWidth: CGFloat = 220
        let labelHeight: CGFloat = 56
        let topBase = max(view.safeAreaInsets.top + 180, ScoreLabel.frame.maxY + 20)
        startCountdownLabel.frame = CGRect(x: (view.bounds.width - labelWidth) / 2,
                                           y: topBase,
                                           width: labelWidth,
                                           height: labelHeight)

        let buttonWidth: CGFloat = 140
        let buttonHeight: CGFloat = 44
        manualStartButton.frame = CGRect(x: (view.bounds.width - buttonWidth) / 2,
                                         y: startCountdownLabel.frame.maxY + 12,
                                         width: buttonWidth,
                                         height: buttonHeight)

        let hintWidth = min(view.bounds.width - 40, 320)
        startHintLabel.frame = CGRect(x: (view.bounds.width - hintWidth) / 2,
                                      y: manualStartButton.frame.maxY + 10,
                                      width: hintWidth,
                                      height: 28)

        autoStartToggleLabel.frame = CGRect(x: manualStartButton.frame.minX - 12,
                                            y: startHintLabel.frame.maxY + 10,
                                            width: 76,
                                            height: 30)
        autoStartSwitch.frame = CGRect(x: autoStartToggleLabel.frame.maxX + 4,
                                       y: autoStartToggleLabel.frame.minY - 1,
                                       width: 52,
                                       height: 32)

        let sliderY = autoStartToggleLabel.frame.maxY + 8
        let sliderWidth = min(view.bounds.width - 40, 260)
        autoStartThresholdSlider.frame = CGRect(x: (view.bounds.width - sliderWidth) / 2,
                                                y: sliderY,
                                                width: sliderWidth,
                                                height: 28)
        autoStartThresholdLabel.frame = CGRect(x: autoStartThresholdSlider.frame.minX,
                                               y: autoStartThresholdSlider.frame.maxY + 4,
                                               width: autoStartThresholdSlider.frame.width,
                                               height: 18)
        autoStartStatusLabel.frame = CGRect(x: autoStartThresholdSlider.frame.minX,
                                            y: autoStartThresholdLabel.frame.maxY + 8,
                                            width: autoStartThresholdSlider.frame.width,
                                            height: 26)

        let bodyRatioTop = autoStartSwitch.isOn
        ? autoStartStatusLabel.frame.maxY
        : autoStartToggleLabel.frame.maxY
        bodyRatioConfigureButton.frame = CGRect(x: (view.bounds.width - 180) / 2,
                                                y: bodyRatioTop + 14,
                                                width: 180,
                                                height: 42)
        bodyRatioStatusLabel.frame = CGRect(x: autoStartThresholdSlider.frame.minX,
                                            y: bodyRatioConfigureButton.frame.maxY + 8,
                                            width: autoStartThresholdSlider.frame.width,
                                            height: 52)
    }

    func enterCameraSetupMode() {
        guard recordingState == .idle else { return }
        recordingState = .setup
        recordingFeedbackNotifier.resetForNewCountdown()
        hasStartedByTrigger = false
        hasAutoStartTimedOut = false
        showPendingScoreLabel(subtitle: "位置合わせ中")
        remainingCountdownSeconds = startCountdownDurationSeconds
        countdownEndTime = nil
        manualStartButton.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.9)
        manualStartButton.setTitle("5秒後に開始", for: .normal)
        startCountdownLabel.text = "位置を合わせてください"
        startHintLabel.text = "タップか声で開始します"
        startCountdownLabel.isHidden = false
        manualStartButton.isHidden = false
        startHintLabel.isHidden = false
        autoStartToggleLabel.isHidden = true
        autoStartSwitch.isHidden = true
        autoStartThresholdSlider.isHidden = true
        autoStartThresholdLabel.isHidden = true
        autoStartStatusLabel.isHidden = true
        bodyRatioConfigureButton.isHidden = true
        bodyRatioStatusLabel.isHidden = true
        startCountdownTimer?.invalidate()
        startCountdownTimer = nil
        updateAutoStartThresholdLabel()
        updateAutoStartControlVisibility()
        startAutoStartMonitoringIfNeeded()
    }

    func beginStartCountdown() {
        guard recordingState == .setup || recordingState == .idle else { return }
        recordingState = .countdown
        recordingFeedbackNotifier.resetForNewCountdown()
        hasStartedByTrigger = false
        hasAutoStartTimedOut = false
        showPendingScoreLabel(subtitle: "カウントダウン中")
        remainingCountdownSeconds = startCountdownDurationSeconds
        countdownEndTime = Date().addingTimeInterval(TimeInterval(startCountdownDurationSeconds))
        recordingFeedbackNotifier.startCountdownNotifications(totalSeconds: startCountdownDurationSeconds)
        manualStartButton.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.9)
        manualStartButton.setTitle("今すぐ開始", for: .normal)
        startHintLabel.text = "必要なら今すぐ開始できます"
        startCountdownLabel.isHidden = false
        manualStartButton.isHidden = false
        startHintLabel.isHidden = false
        autoStartToggleLabel.isHidden = !showsAdvancedStartControls
        autoStartSwitch.isHidden = !showsAdvancedStartControls
        bodyRatioConfigureButton.isHidden = true
        bodyRatioStatusLabel.isHidden = true
        updateCountdownLabelText()
        updateAutoStartThresholdLabel()
        updateAutoStartControlVisibility()
        updateBodyRatioStatusLabel(message: nil, textColor: UIColor.white.withAlphaComponent(0.92))
        startCountdownTimer?.invalidate()
        startCountdownTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.tickStartCountdown()
        }
        startCountdownTimer?.tolerance = 0.02
        startAutoStartMonitoringIfNeeded()
    }

    func tickStartCountdown() {
        guard let countdownEndTime else { return }

        // 終了時刻との差分から残り秒を算出し、処理負荷によるテンポ揺れを抑える。
        let secondsLeft = max(0, Int(ceil(countdownEndTime.timeIntervalSinceNow)))
        if secondsLeft != remainingCountdownSeconds {
            remainingCountdownSeconds = secondsLeft
        }

        if remainingCountdownSeconds <= 0 {
            if autoStartSwitch.isOn && hasAutoStartTimedOut {
                startCountdownTimer?.invalidate()
                startCountdownTimer = nil
                self.countdownEndTime = nil
                startCountdownLabel.text = "手動で開始してください"
                return
            }
            self.countdownEndTime = nil
            beginRecordingFromTrigger(.countdown)
            return
        }
        updateCountdownLabelText()
    }

    func updateCountdownLabelText() {
        startCountdownLabel.text = "開始まで \(remainingCountdownSeconds)秒"
    }

    private func beginRecordingFromTrigger(_ source: StartTriggerSource) {
        guard recordingState == .countdown || recordingState == .idle else { return }
        guard !hasStartedByTrigger else { return }
        hasStartedByTrigger = true
        if let lastScoredStudentPose {
            updateScoreLabel(with: lastScoredStudentPose)
        } else {
            showPendingScoreLabel(subtitle: "計測中")
        }
        recordingFeedbackNotifier.stopCountdownNotifications()
        stopAutoStartMonitoring()
        startCountdownTimer?.invalidate()
        startCountdownTimer = nil
        countdownEndTime = nil
        startCountdownLabel.isHidden = true
        manualStartButton.isHidden = true
        startHintLabel.isHidden = true
        autoStartToggleLabel.isHidden = true
        autoStartSwitch.isHidden = true
        autoStartThresholdSlider.isHidden = true
        autoStartThresholdLabel.isHidden = true
        autoStartStatusLabel.isHidden = true
        bodyRatioConfigureButton.isHidden = true
        bodyRatioStatusLabel.isHidden = true

        // 開始トリガーを一本化し、録画開始と再生開始を同時に揃える。
        applyResolvedRatioForCurrentMenu()
        player?.seek(to: .zero)
        player?.play()
        recordingFeedbackNotifier.notifyRecordingStartIfNeeded()
        startRecordingSession()
        print("Recording started by trigger: \(source)")
    }

    // --- Auto Start Monitoring ---

    @objc func handleAutoStartSwitchChanged() {
        UserDefaults.standard.set(autoStartSwitch.isOn, forKey: autoStartEnabledUserDefaultsKey)
        updateAutoStartControlVisibility()
        if recordingState == .countdown {
            hasAutoStartTimedOut = false
            startAutoStartMonitoringIfNeeded()
        }
    }

    @objc func handleAutoStartThresholdChanged() {
        UserDefaults.standard.set(autoStartThresholdSlider.value, forKey: autoStartThresholdUserDefaultsKey)
        updateAutoStartThresholdLabel()
    }

    func loadAutoStartSettings() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: autoStartEnabledUserDefaultsKey) == nil {
            defaults.set(false, forKey: autoStartEnabledUserDefaultsKey)
        }
        if defaults.object(forKey: autoStartThresholdUserDefaultsKey) == nil {
            defaults.set(defaultAutoStartThreshold, forKey: autoStartThresholdUserDefaultsKey)
        }

        autoStartSwitch.isOn = defaults.bool(forKey: autoStartEnabledUserDefaultsKey)
        let threshold = defaults.float(forKey: autoStartThresholdUserDefaultsKey)
        autoStartThresholdSlider.value = max(autoStartThresholdSlider.minimumValue,
                                             min(autoStartThresholdSlider.maximumValue, threshold))
        updateAutoStartThresholdLabel()
    }

    func updateAutoStartThresholdLabel() {
        let percent = Int((autoStartThresholdSlider.value * 100).rounded())
        autoStartThresholdLabel.text = "閾値: \(percent)%"
    }

    func updateAutoStartControlVisibility() {
        let shouldShowDetail = showsAdvancedStartControls && autoStartSwitch.isOn && (recordingState == .countdown || recordingState == .setup)
        autoStartToggleLabel.isHidden = !showsAdvancedStartControls || (recordingState != .countdown && recordingState != .setup)
        autoStartSwitch.isHidden = !showsAdvancedStartControls || (recordingState != .countdown && recordingState != .setup)
        autoStartThresholdSlider.isHidden = !shouldShowDetail
        autoStartThresholdLabel.isHidden = !shouldShowDetail
        autoStartStatusLabel.isHidden = !shouldShowDetail
        layoutStartTriggerUI()
    }

    func startAutoStartMonitoringIfNeeded() {
        stopAutoStartMonitoring()

        guard recordingState == .setup || recordingState == .countdown else { return }
        guard isAudioStartEnabled else {
            autoStartStatusLabel.text = nil
            return
        }

        let audioSession = AVAudioSession.sharedInstance()
        switch audioSession.recordPermission {
        case .granted:
            break
        case .denied:
            autoStartStatusLabel.text = "マイク許可が必要です"
            return
        case .undetermined:
            autoStartStatusLabel.text = "マイク許可を確認中"
            audioSession.requestRecordPermission { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.autoStartStatusLabel.text = granted ? "待機中（音量監視ON）" : "マイク許可が必要です"
                    if granted {
                        self.startAutoStartMonitoringIfNeeded()
                    }
                }
            }
            return
        @unknown default:
            autoStartStatusLabel.text = "音量監視を開始できません"
            return
        }

        guard prepareAudioMeterRecorder() else {
            autoStartStatusLabel.text = "音量監視を開始できません"
            return
        }

        autoStartStatusLabel.text = "待機中（音量監視ON）"
        audioStartArmedAt = Date().addingTimeInterval(audioStartArmingDelaySeconds)
        audioStartConsecutiveHitCount = 0
        audioMeterTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
            self?.pollAudioLevelAndStartIfNeeded()
        }
        if recordingState == .countdown {
            autoStartTimeoutTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(autoStartTimeoutSeconds),
                                                         repeats: false) { [weak self] _ in
                self?.handleAutoStartTimeout()
            }
        }
    }

    func stopAutoStartMonitoring() {
        audioMeterTimer?.invalidate()
        audioMeterTimer = nil
        autoStartTimeoutTimer?.invalidate()
        autoStartTimeoutTimer = nil
        audioMeterRecorder?.stop()
        audioMeterRecorder = nil
        audioStartArmedAt = nil
        audioStartConsecutiveHitCount = 0
    }

    func prepareAudioMeterRecorder() -> Bool {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playAndRecord, options: [.defaultToSpeaker, .mixWithOthers])
            try audioSession.setActive(true)

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatAppleLossless),
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.min.rawValue
            ]
            let meterURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("autostart-meter.caf")
            audioMeterRecorder = try AVAudioRecorder(url: meterURL, settings: settings)
            audioMeterRecorder?.isMeteringEnabled = true
            return audioMeterRecorder?.record() ?? false
        } catch {
            print("Audio meter setup failed: \(error)")
            return false
        }
    }

    func pollAudioLevelAndStartIfNeeded() {
        guard recordingState == .setup || recordingState == .countdown else { return }
        guard isAudioStartEnabled else { return }
        guard audioStartArmedAt.map({ Date() >= $0 }) ?? false else { return }

        audioMeterRecorder?.updateMeters()
        let power = audioMeterRecorder?.averagePower(forChannel: 0) ?? -160.0
        let normalizedLevel = normalizedAudioLevel(fromDecibel: power)
        let currentPercent = Int((normalizedLevel * 100).rounded())
        autoStartStatusLabel.text = "音量 \(currentPercent)% / 閾値 \(Int((effectiveAudioStartThreshold * 100).rounded()))%"

        if normalizedLevel >= effectiveAudioStartThreshold {
            audioStartConsecutiveHitCount += 1
        } else {
            audioStartConsecutiveHitCount = 0
        }

        if audioStartConsecutiveHitCount >= audioStartRequiredConsecutiveHits && recordingState == .setup {
            beginStartCountdown()
        }
    }

    func normalizedAudioLevel(fromDecibel value: Float) -> Float {
        let minDB: Float = -60.0
        if value <= minDB { return 0.0 }
        if value >= 0.0 { return 1.0 }
        return (value - minDB) / abs(minDB)
    }

    func handleAutoStartTimeout() {
        guard recordingState == .countdown else { return }
        guard !hasStartedByTrigger else { return }
        guard autoStartSwitch.isOn else { return }

        hasAutoStartTimedOut = true
        audioMeterTimer?.invalidate()
        audioMeterTimer = nil
        autoStartTimeoutTimer?.invalidate()
        autoStartTimeoutTimer = nil
        audioMeterRecorder?.stop()
        audioMeterRecorder = nil

        manualStartButton.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.95)
        autoStartStatusLabel.text = "自動開始タイムアウト"
    }

    func updateBodyRatioStatusLabel(message: String?, textColor: UIColor) {
        bodyRatioStatusLabel.textColor = textColor
        if let message {
            bodyRatioStatusLabel.text = message
            return
        }
        let ratioSummary = String(format: "R肩 %.2f / L肩 %.2f / R腰 %.2f",
                                  currentResolvedRatioSnapshot.originToRightShoulder,
                                  currentResolvedRatioSnapshot.originToLeftShoulder,
                                  currentResolvedRatioSnapshot.originToRightHip)
        switch lastRatioResolutionSource {
        case .cache:
            bodyRatioStatusLabel.text = "体格補正: この先生は計算済み（再利用）\n\(ratioSummary)"
        case .calculatedNow:
            bodyRatioStatusLabel.text = "体格補正: この先生を計算して適用\n\(ratioSummary)"
        case .recalculatedByTeacherVersionUpdate:
            bodyRatioStatusLabel.text = "体格補正: 先生データ更新を検知して再計算\n\(ratioSummary)"
        case .fallbackToUserProfile:
            bodyRatioStatusLabel.text = "体格補正: ユーザー基準値を適用\n\(ratioSummary)"
        case .fallbackToDefault:
            bodyRatioStatusLabel.text = "体格補正: 未設定（既定値を使用）\n\(ratioSummary)"
        }
    }

    /// `recordingMenuID` に対応する姿勢評価ルールを1回だけ解決し、`recordingPoseRule` に保持する。
    /// 解決ロジック自体は `PoseRuleResolver` に切り出してある。
    /// `usesLegacyDefaultPoseRule` が有効かつ `recordingMenuID` が未設定の場合のみ、
    /// スクワット向けルールをフォールバックとして使う。
    func resolvePoseRuleForCurrentMenu() {
        recordingPoseRule = PoseRuleResolver().resolve(
            menuID: recordingMenuID,
            legacyFallbackMenuID: usesLegacyDefaultPoseRule ? "squat" : nil
        )
    }

    func applyResolvedRatioForCurrentMenu() {
        if let menuID = recordingMenuID {
            let cachedVersion = menuCalibrationStore.cachedTeacherVersion(menuID: menuID)
            if let cached = menuCalibrationStore.loadSnapshot(menuID: menuID, teacherVersion: recordingTeacherVersion) {
                teacherStudentRatio.applyForSession(cached)
                currentResolvedRatioSnapshot = cached
                lastRatioResolutionSource = .cache
                return
            }

            if let userProfile = userCalibrationProfileStore.load() {
                let teacherProfile = TeacherReferenceProfileProvider.snapshot(menuID: menuID, teacherVersion: recordingTeacherVersion)
                let resolved = userProfile.normalized(by: teacherProfile)
                if menuCalibrationStore.save(snapshot: resolved, menuID: menuID, teacherVersion: recordingTeacherVersion) {
                    teacherStudentRatio.applyForSession(resolved)
                    currentResolvedRatioSnapshot = resolved
                    if let cachedVersion, cachedVersion != recordingTeacherVersion {
                        lastRatioResolutionSource = .recalculatedByTeacherVersionUpdate
                    } else {
                        lastRatioResolutionSource = .calculatedNow
                    }
                } else {
                    teacherStudentRatio.applyForSession(userProfile)
                    currentResolvedRatioSnapshot = userProfile
                    lastRatioResolutionSource = .fallbackToUserProfile
                }
                return
            }
        }

        if let userProfile = userCalibrationProfileStore.load() {
            teacherStudentRatio.applyForSession(userProfile)
            currentResolvedRatioSnapshot = userProfile
            lastRatioResolutionSource = .fallbackToUserProfile
            return
        }

        teacherStudentRatio.reloadPersistedValues()
        currentResolvedRatioSnapshot = teacherStudentRatio.currentSnapshot()
        lastRatioResolutionSource = .fallbackToDefault
    }

    func syncCalibrationCompletionFlag() {
        UserDefaults.standard.set(userCalibrationProfileStore.hasValue(),
                                  forKey: CalibrationStorageKeys.completionFlag)
    }

    func configureScoreLabelAppearance() {
        ScoreLabel.numberOfLines = 2
        ScoreLabel.textAlignment = .left
        ScoreLabel.lineBreakMode = .byTruncatingTail
        ScoreLabel.adjustsFontSizeToFitWidth = false
        ScoreLabel.layer.cornerRadius = 12
        ScoreLabel.layer.masksToBounds = true
        ScoreLabel.layer.borderWidth = 1
        ScoreLabel.layer.borderColor = UIColor.white.withAlphaComponent(0.35).cgColor
        ScoreLabel.backgroundColor = UIColor.black.withAlphaComponent(0.55)
    }

    func layoutScoreLabel() {
        let horizontalInset: CGFloat = 16
        let topOffset: CGFloat = 90
        let maxWidth = view.bounds.width - (horizontalInset * 2)
        let width = min(maxWidth, 240)
        let height: CGFloat = 72
        ScoreLabel.frame = CGRect(x: horizontalInset,
                                  y: view.safeAreaInsets.top + topOffset,
                                  width: width,
                                  height: height)
    }

    func updateScoreLabel(with studentPose: Pose) {
        let level = PoseScoreEvaluation.level(for: studentPose.score)
        let concernNames = PoseScoreEvaluation.concernJointNames(in: studentPose, limit: 2)
            .map { PoseScoreEvaluation.displayName(for: $0) }
        let concernText = concernNames.isEmpty ? "要注意:なし" : "要注意: \(concernNames.joined(separator: "・"))"
        let scoreText = String(format: "%.0f%%", studentPose.score * 100)

        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 26, weight: .bold),
            .foregroundColor: UIColor.white
        ]
        let subtitleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: UIColor.white.withAlphaComponent(0.95)
        ]
        let combined = NSMutableAttributedString(string: " \(scoreText) \(level.label)\n", attributes: titleAttributes)
        combined.append(NSAttributedString(string: " \(concernText)", attributes: subtitleAttributes))

        ScoreLabel.attributedText = combined
        ScoreLabel.backgroundColor = level.color.withAlphaComponent(0.28)
        ScoreLabel.layer.borderColor = level.color.withAlphaComponent(0.9).cgColor
        layoutScoreLabel()
    }

    func showPendingScoreLabel(subtitle: String) {
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 26, weight: .bold),
            .foregroundColor: UIColor.white
        ]
        let subtitleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: UIColor.white.withAlphaComponent(0.95)
        ]
        let combined = NSMutableAttributedString(string: " --% 計測中\n", attributes: titleAttributes)
        combined.append(NSAttributedString(string: " \(subtitle)", attributes: subtitleAttributes))
        ScoreLabel.attributedText = combined
        ScoreLabel.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        ScoreLabel.layer.borderColor = UIColor.white.withAlphaComponent(0.35).cgColor
        layoutScoreLabel()
    }
}

import Foundation

struct TrainingMenu: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let description: String
    let focusPoints: [String]
    let estimatedDurationMinutes: Int?
    let videoFileName: String?
    let teacherVersion: Int

    init(id: String,
         title: String,
         description: String,
         focusPoints: [String],
         estimatedDurationMinutes: Int?,
         videoFileName: String?,
         teacherVersion: Int = 1) {
        self.id = id
        self.title = title
        self.description = description
        self.focusPoints = focusPoints
        self.estimatedDurationMinutes = estimatedDurationMinutes
        self.videoFileName = videoFileName
        self.teacherVersion = teacherVersion
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case description
        case focusPoints
        case estimatedDurationMinutes
        case videoFileName
        case teacherVersion
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decode(String.self, forKey: .description)
        focusPoints = try container.decode([String].self, forKey: .focusPoints)
        estimatedDurationMinutes = try container.decodeIfPresent(Int.self, forKey: .estimatedDurationMinutes)
        videoFileName = try container.decodeIfPresent(String.self, forKey: .videoFileName)
        teacherVersion = try container.decodeIfPresent(Int.self, forKey: .teacherVersion) ?? 1
    }

    static let sampleData: [TrainingMenu] = [
        TrainingMenu(
            id: "squat",
            title: "スクワット",
            description: "下半身全体を鍛える基本メニュー。股関節と膝の連動を意識し、背筋を伸ばして行う。",
            focusPoints: [
                "膝がつま先より前に出ないようにする",
                "胸を張り背中を丸めない",
                "かかとに体重を乗せる"
            ],
            estimatedDurationMinutes: 5,
            videoFileName: "bg_blue.mp4"
        ),
        TrainingMenu(
            id: "deadlift",
            title: "デッドリフト",
            description: "背面全体を使う複合トレーニング。腰を痛めないフォームの習得が重要。",
            focusPoints: [
                "背中をまっすぐ保つ",
                "バーを体に近づけたまま引き上げる",
                "肩をすくめず、肩甲骨を寄せる"
            ],
            estimatedDurationMinutes: 4,
            videoFileName: "bg_blue.mp4"
        ),
        TrainingMenu(
            id: "pushup",
            title: "プッシュアップ",
            description: "上半身の押す動作を鍛える自重トレーニング。胸・肩・腕をバランスよく鍛える。",
            focusPoints: [
                "身体を一直線に保つ",
                "肘は45度程度に開く",
                "胸を床に近づけて十分に下ろす"
            ],
            estimatedDurationMinutes: 3,
            videoFileName: "bg_blue.mp4"
        )
    ]
}

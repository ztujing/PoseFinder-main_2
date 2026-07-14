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
            title: "スクワット基礎",
            description: "下半身の安定性と膝の向きを確認する基本メニューです。しゃがむ深さよりも、姿勢を保って動作を反復できることを優先します。",
            focusPoints: [
                "膝がつま先と同じ方向を向いている",
                "背中が丸まらない",
                "かかとが浮かない",
                "しゃがむ深さが毎回そろっている"
            ],
            estimatedDurationMinutes: 3,
            videoFileName: "squat.mp4",
            teacherVersion: 2
        ),
        TrainingMenu(
            id: "plank",
            title: "プランク基礎",
            description: "体幹を安定させ、頭から足まで一直線を保つ感覚を確認する基本メニューです。静止姿勢の崩れを観察しやすいよう、姿勢の保持を優先します。",
            focusPoints: [
                "頭から足まで一直線を保っている",
                "腰が落ちたり反ったりしていない",
                "肩の真下に肘を置いている",
                "呼吸を止めずに姿勢を保っている"
            ],
            estimatedDurationMinutes: 3,
            videoFileName: "plank.mp4",
            teacherVersion: 2
        ),
        TrainingMenu(
            id: "pushup",
            title: "プッシュアップ基礎",
            description: "上半身を押す動作と体幹の安定性を確認する基本メニューです。回数よりも、頭から足までの一直線を保つことを優先します。",
            focusPoints: [
                "頭から足まで一直線を保っている",
                "肘が開きすぎていない",
                "胸を床に近づけている",
                "腰が落ちたり反ったりしていない"
            ],
            estimatedDurationMinutes: 3,
            videoFileName: "pushup.mp4"
        )
    ]
}

import XCTest
@testable import PoseFinder

final class TrainingMenuLocalDataSourceTests: XCTestCase {
    var dataSource: TrainingMenuLocalDataSource!

    override func setUp() {
        super.setUp()
        dataSource = TrainingMenuLocalDataSource()
    }

    func testFetchTrainingMenus_returnsMenus() async throws {
        let menus = try await dataSource.fetchTrainingMenus()
        XCTAssertFalse(menus.isEmpty, "menus should not be empty")
        XCTAssertEqual(menus.count, 3)
        XCTAssertEqual(menus[0].id, "squat")
        XCTAssertEqual(menus[0].videoFileName, "squat.mp4")
        XCTAssertEqual(menus[1].id, "plank")
        XCTAssertEqual(menus[1].videoFileName, "plank.mp4")
        XCTAssertEqual(menus[2].id, "pushup")
        XCTAssertEqual(menus[2].videoFileName, "pushup.mp4")
    }

    func testGetVideoURL_nonexistent_returnsNil() {
        let url = dataSource.getVideoURL(for: "no-such-file.mp4")
        XCTAssertNil(url)
    }

    func testRecordingSessionRepositoryLoadsTrainingMenuMetadata() throws {
        let directoryURL = try makeSessionDirectory(
            metadata: """
            {
              "camera" : {
                "position" : "front",
                "preset" : "high"
              },
              "createdAt" : "2026-05-19T10:00:00.000Z",
              "device" : {
                "model" : "iPhone",
                "os" : "iOS 26.2"
              },
              "pose" : {
                "coords" : "normalized",
                "file" : "pose.ndjson",
                "jointSet" : "coco17"
              },
              "schemaVersion" : 1,
              "sessionId" : "session-training-menu-test",
              "trainingMenu" : {
                "id" : "plank",
                "teacherVersion" : 1,
                "teacherVideoFileName" : "plank.mp4"
              },
              "video" : {
                "codec" : "h264",
                "file" : "video.mp4",
                "fps" : 30,
                "size" : [1080, 1920]
              }
            }
            """
        )
        defer { try? FileManager.default.removeItem(at: directoryURL.deletingLastPathComponent()) }

        let repository = RecordingSessionRepository()
        let result = repository.reloadSession(at: directoryURL)

        guard case .success(let session) = result else {
            XCTFail("session load failed: \(result)")
            return
        }

        XCTAssertEqual(session.trainingMenu?.id, "plank")
        XCTAssertEqual(session.trainingMenu?.teacherVersion, 1)
        XCTAssertEqual(session.trainingMenu?.teacherVideoFileName, "plank.mp4")
    }

    private func makeSessionDirectory(metadata: String) throws -> URL {
        let rootURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("PoseFinderSessionTests-\(UUID().uuidString)", isDirectory: true)
        let directoryURL = rootURL.appendingPathComponent("session-training-menu-test", isDirectory: true)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        try Data().write(to: directoryURL.appendingPathComponent("video.mp4"))
        try Data().write(to: directoryURL.appendingPathComponent("pose.ndjson"))
        guard let metadataData = metadata.data(using: .utf8) else {
            throw NSError(domain: "PoseFinderTests", code: 1)
        }
        try metadataData.write(to: directoryURL.appendingPathComponent("session.json"))

        return directoryURL
    }
}

import Combine
import Foundation

final class TrainingMenuDetailViewModel: ObservableObject {
    @Published private(set) var menu: TrainingMenu

    private let repository: TrainingMenuRepository

    init(menu: TrainingMenu, repository: TrainingMenuRepository = TrainingMenuRepository()) {
        self.menu = menu
        self.repository = repository
    }

    func videoURL() -> URL? {
        guard let fileName = menu.videoFileName else { return nil }
        return repository.resolveVideoURL(for: fileName)
    }
}

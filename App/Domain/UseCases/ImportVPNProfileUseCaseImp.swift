import Foundation

struct ImportVPNProfileUseCaseImp: ImportVPNProfileUseCase {
    let repository: any VPNRepository
    let profileReader: any VPNProfileReader

    func execute(from url: URL) async throws {
        let profile = try profileReader.read(from: url)
        try await repository.install(profile)
    }
}

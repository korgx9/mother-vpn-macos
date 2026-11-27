import Foundation

@MainActor
protocol ImportVPNProfileUseCase {
    func execute(from url: URL) async throws
}

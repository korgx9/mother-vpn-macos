struct ControlVPNUseCaseImp: ControlVPNUseCase {
    let repository: any VPNRepository

    func execute() async throws {
        switch repository.snapshot.status {
        case .connected, .connecting, .reconnecting:
            repository.disconnect()
        case .disconnected:
            try await repository.load()
            try repository.connect()
        case .unavailable, .disconnecting:
            break
        }
    }
}

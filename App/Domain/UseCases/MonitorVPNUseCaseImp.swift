struct MonitorVPNUseCaseImp: MonitorVPNUseCase {
    let repository: any VPNRepository

    func execute() async throws {
        try await repository.load()
    }

    func observe(_ onChange: @escaping (VPNSnapshot) -> Void) {
        repository.onChange = onChange
        onChange(repository.snapshot)
    }
}

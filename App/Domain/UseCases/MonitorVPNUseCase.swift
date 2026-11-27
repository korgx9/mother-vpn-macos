@MainActor
protocol MonitorVPNUseCase {
    func execute() async throws
    func observe(_ onChange: @escaping (VPNSnapshot) -> Void)
}

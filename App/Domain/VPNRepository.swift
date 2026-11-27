@MainActor
protocol VPNRepository: AnyObject {
    var snapshot: VPNSnapshot { get }
    var onChange: ((VPNSnapshot) -> Void)? { get set }

    func load() async throws
    func install(_ profile: VPNProfile) async throws
    func connect() throws
    func disconnect()
}

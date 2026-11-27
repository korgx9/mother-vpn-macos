import Foundation
import NetworkExtension
import OSLog

@MainActor
final class NetworkExtensionVPNRepository: VPNRepository {
    private var manager: NETunnelProviderManager?
    private var statusObserver: NSObjectProtocol?
    private var connectionFailure: VPNConnectionFailure?
    private var connectionAttemptID = UUID()
    private var transition: Transition?

    var onChange: ((VPNSnapshot) -> Void)?

    var snapshot: VPNSnapshot {
        VPNSnapshot(
            status: status,
            profileName: manager?.localizedDescription,
            connectionFailure: connectionFailure
        )
    }

    deinit {
        if let statusObserver {
            NotificationCenter.default.removeObserver(statusObserver)
        }
    }

    func load() async throws {
        // Keep observing the same connection until its pending transition completes.
        guard transition == nil else { return }
        let providerIdentifier = try VPNConfiguration.providerIdentifier()
        let savedManager = try await findManager(providerIdentifier: providerIdentifier)
        setManager(savedManager)
        publish()
    }

    func install(_ profile: VPNProfile) async throws {
        try await load()
        guard status.canImport else { throw VPNError.activeTunnel }

        let providerIdentifier = try VPNConfiguration.providerIdentifier()
        invalidatePendingConnectionFailure()

        let profileManager = manager ?? NETunnelProviderManager()
        let previousReference = profileManager.protocolConfiguration?.passwordReference
        let newReference = try ProfileKeychain.store(profile.configuration)

        let tunnelProtocol = NETunnelProviderProtocol()
        tunnelProtocol.providerBundleIdentifier = providerIdentifier
        tunnelProtocol.serverAddress = VPNConfiguration.transportName
        tunnelProtocol.passwordReference = newReference

        do {
            try await saveProfile(named: profile.name, protocol: tunnelProtocol, using: profileManager)
        } catch {
            ProfileKeychain.delete(reference: newReference)
            throw error
        }

        setManager(profileManager)
        if let previousReference {
            ProfileKeychain.delete(reference: previousReference)
        }
        publish()
    }

    func connect() throws {
        guard let manager else { throw VPNError.missingProfile }
        guard status == .disconnected else { return }
        let connection = manager.connection
        invalidatePendingConnectionFailure()
        try connection.startVPNTunnel()
        transition = .starting
        VPNLog.app.info("Tunnel start requested")
        publish()
    }

    func disconnect() {
        guard let connection = manager?.connection else { return }
        invalidatePendingConnectionFailure()
        transition = .stopping
        connection.stopVPNTunnel()
        VPNLog.app.info("Tunnel stop requested")
        publish()
    }
}

private extension NetworkExtensionVPNRepository {
    var status: VPNStatus {
        guard let connection = manager?.connection else { return .unavailable }
        switch transition {
        case .stopping: return .disconnecting
        case .starting: return .connecting
        case nil: break
        }

        switch connection.status {
        case .invalid, .disconnected: return .disconnected
        case .connecting: return .connecting
        case .connected: return .connected
        case .reasserting: return .reconnecting
        case .disconnecting: return .disconnecting
        @unknown default: return .unavailable
        }
    }

    enum Transition {
        case starting
        case stopping
    }

    func findManager(providerIdentifier: String) async throws -> NETunnelProviderManager? {
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        return managers.first { manager in
            let tunnelProtocol = manager.protocolConfiguration as? NETunnelProviderProtocol
            return tunnelProtocol?.providerBundleIdentifier == providerIdentifier
        }
    }

    func saveProfile(
        named profileName: String,
        protocol tunnelProtocol: NETunnelProviderProtocol,
        using manager: NETunnelProviderManager
    ) async throws {
        let previousProtocol = manager.protocolConfiguration
        let previousDescription = manager.localizedDescription
        let wasEnabled = manager.isEnabled

        manager.protocolConfiguration = tunnelProtocol
        manager.localizedDescription = profileName
        manager.isEnabled = true

        do {
            try await manager.saveToPreferences()
        } catch {
            manager.protocolConfiguration = previousProtocol
            manager.localizedDescription = previousDescription
            manager.isEnabled = wasEnabled
            throw error
        }
    }

    func setManager(_ manager: NETunnelProviderManager?) {
        if let statusObserver {
            NotificationCenter.default.removeObserver(statusObserver)
        }
        self.manager = manager
        statusObserver = nil
        guard let connection = manager?.connection else { return }
        let connectionID = ObjectIdentifier(connection)
        statusObserver = NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange, object: connection, queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.handleStatusChange(connectionID: connectionID)
            }
        }
    }

    func handleStatusChange(connectionID: ObjectIdentifier) async {
        guard let connection = manager?.connection,
              ObjectIdentifier(connection) == connectionID else {
            return
        }

        let systemStatus = connection.status
        VPNLog.app.info("Network Extension status changed: \(systemStatus.rawValue, privacy: .public)")

        switch (systemStatus, transition) {
        case (.connected, .starting):
            transition = nil
            publish()

        case (.disconnected, .starting), (.invalid, .starting):
            let failedAttempt = connectionAttemptID
            transition = nil
            publish()
            await recordStartFailure(for: connection, attempt: failedAttempt)

        case (.disconnected, _), (.invalid, _):
            transition = nil
            publish()

        default:
            publish()
        }
    }

    func recordStartFailure(for connection: NEVPNConnection, attempt: UUID) async {
        let failure: VPNConnectionFailure

        do {
            try await connection.fetchLastDisconnectError()
            failure = .startFailed
        } catch {
            failure = .system(error)
        }

        guard connectionAttemptID == attempt,
              connection === manager?.connection,
              status == .disconnected else {
            return
        }

        connectionFailure = failure
        publish()
    }

    func invalidatePendingConnectionFailure() {
        connectionAttemptID = UUID()
        connectionFailure = nil
    }

    func publish() {
        onChange?(snapshot)
    }
}

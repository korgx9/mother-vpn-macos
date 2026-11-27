import Foundation
import NetworkExtension
import WireGuardKit
import OSLog

final class PacketTunnelProvider: NEPacketTunnelProvider {
    private lazy var adapter = WireGuardAdapter(with: self) { [weak self] level, message in
        guard level == .error else { return }
        self?.logBackendError(message)
    }

    override func startTunnel(options: [String: NSObject]?,
                              completionHandler: @escaping (Error?) -> Void) {
        VPNLog.tunnel.info("Starting packet tunnel")

        guard let reference = (protocolConfiguration as? NETunnelProviderProtocol)?.passwordReference else {
            VPNLog.tunnel.error("Packet tunnel is missing its profile reference")
            completionHandler(TunnelError.missingProfile)
            return
        }

        let data: Data
        do {
            data = try ProfileKeychain.read(reference: reference)
        } catch {
            logFailure(error, stage: .readProfile)
            completionHandler(TunnelError.storageFailed)
            return
        }

        let tunnel: TunnelConfiguration
        do {
            tunnel = try AmneziaWGProfileParser.parse(data)
        } catch {
            logFailure(error, stage: .parseProfile)
            completionHandler(TunnelError.invalidProfile)
            return
        }

        adapter.start(tunnelConfiguration: tunnel) { [weak self] error in
            if let error {
                self?.logFailure(error, stage: .start)
                completionHandler(TunnelError.startFailed)
            } else {
                VPNLog.tunnel.info("AmneziaWG backend started")
                completionHandler(nil)
            }
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason,
                             completionHandler: @escaping () -> Void) {
        VPNLog.tunnel.info("Stopping packet tunnel, reason: \(reason.rawValue, privacy: .public)")
        adapter.stop { [weak self] error in
            if let error { self?.logFailure(error, stage: .stop) }
            completionHandler()
        }
    }

    private enum TunnelError: Int, LocalizedError, CustomNSError {
        case missingProfile = 1
        case invalidProfile
        case startFailed
        case storageFailed

        static var errorDomain: String { VPNConfiguration.tunnelErrorDomain }

        var errorCode: Int { rawValue }

        var errorUserInfo: [String: Any] {
            [NSLocalizedDescriptionKey: errorDescription ?? L10n.vpnError]
        }

        var errorDescription: String? {
            switch self {
            case .missingProfile: L10n.tunnelProfileMissing
            case .invalidProfile: L10n.tunnelProfileInvalid
            case .startFailed: L10n.tunnelStartFailed
            case .storageFailed: L10n.tunnelStorageFailed
            }
        }
    }
}

private extension PacketTunnelProvider {
    enum Stage: String {
        case readProfile, parseProfile, start, stop
    }

    func logBackendError(_ message: String) {
        let failure: String
        if message.hasPrefix("Unable to dup tun fd:") {
            failure = "could not duplicate the tunnel descriptor"
        } else if message.hasPrefix("Unable to set tun fd as non blocking:") {
            failure = "could not set the tunnel descriptor to nonblocking"
        } else if message.hasPrefix("Unable to create new tun device from fd:") {
            failure = "could not initialize the macOS tunnel interface"
        } else if message.hasPrefix("Unable to set IPC settings:") {
            failure = "rejected the tunnel configuration"
        } else {
            return
        }
        VPNLog.tunnel.error("AmneziaWG backend: \(failure, privacy: .public)")
    }

    func logFailure(_ error: Error, stage: Stage) {
        if case ProfileKeychain.StorageError.keychain(let status) = error {
            VPNLog.tunnel.error("Keychain read failed with OSStatus \(status, privacy: .public)")
            return
        }

        if case WireGuardAdapterError.startWireGuardBackend(let code) = error {
            VPNLog.tunnel.error("AmneziaWG backend returned \(code, privacy: .public)")
            return
        }

        let failure = error as NSError
        VPNLog.tunnel.error("Tunnel stage \(stage.rawValue, privacy: .public) failed (\(failure.domain, privacy: .public): \(failure.code, privacy: .public))")
    }
}

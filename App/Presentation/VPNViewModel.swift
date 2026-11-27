import Foundation
import Observation
import OSLog

@Observable
@MainActor
final class VPNViewModel {
    private let monitorVPN: any MonitorVPNUseCase
    private let importVPNProfile: any ImportVPNProfileUseCase
    private let controlVPN: any ControlVPNUseCase

    private var snapshot = VPNSnapshot(
        status: .unavailable,
        profileName: nil,
        connectionFailure: nil
    )
    private var hasLoadedPreferences = false
    private var operationError: String?

    private(set) var isPerformingOperation = false

    var status: VPNStatus { snapshot.status }
    var profileName: String? { snapshot.profileName }
    var error: String? { operationError ?? snapshot.connectionFailure?.message }

    var connectionButtonTitle: String {
        switch status {
        case .connected: L10n.disconnect
        case .connecting, .reconnecting: L10n.cancel
        case .unavailable, .disconnected, .disconnecting: L10n.connect
        }
    }

    var importButtonTitle: String {
        profileName == nil ? L10n.importProfile : L10n.replaceProfile
    }

    var canToggleConnection: Bool {
        guard hasLoadedPreferences, !isPerformingOperation else { return false }

        switch status {
        case .unavailable, .disconnecting:
            return false
        case .disconnected, .connecting, .connected, .reconnecting:
            return true
        }
    }

    var canImportProfile: Bool {
        hasLoadedPreferences && !isPerformingOperation && status.canImport
    }

    var canRetryLoading: Bool {
        !hasLoadedPreferences && !isPerformingOperation
    }

    init(
        monitorVPN: any MonitorVPNUseCase,
        importVPNProfile: any ImportVPNProfileUseCase,
        controlVPN: any ControlVPNUseCase
    ) {
        self.monitorVPN = monitorVPN
        self.importVPNProfile = importVPNProfile
        self.controlVPN = controlVPN

        monitorVPN.observe { [weak self] snapshot in
            self?.snapshot = snapshot
        }
    }

    func load() async {
        await perform(.loadPreferences) {
            try await monitorVPN.execute()
            hasLoadedPreferences = true
        }
    }

    func importProfile(_ result: Result<URL, any Error>) async {
        await perform(.importProfile) {
            let url = try result.get()
            try await importVPNProfile.execute(from: url)
        }
    }

    func toggleConnection() async {
        await perform(.toggleConnection) {
            try await controlVPN.execute()
        }
    }
}

private extension VPNViewModel {
    enum Operation: String {
        case loadPreferences
        case importProfile
        case toggleConnection
    }

    func perform(_ operation: Operation, action: () async throws -> Void) async {
        guard !isPerformingOperation else { return }

        isPerformingOperation = true
        operationError = nil
        defer { isPerformingOperation = false }

        do {
            try await action()
            VPNLog.app.info("Operation completed: \(operation.rawValue, privacy: .public)")
        } catch is CancellationError {
            return
        } catch {
            let failure = error as NSError
            VPNLog.app.error("Operation \(operation.rawValue, privacy: .public) failed (\(failure.domain, privacy: .public): \(failure.code, privacy: .public))")
            operationError = error.localizedDescription
        }
    }
}

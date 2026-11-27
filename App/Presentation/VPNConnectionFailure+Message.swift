import Foundation

extension VPNConnectionFailure {
    var message: String {
        switch self {
        case .startFailed: L10n.connectionFailed
        case .system(let error): error.localizedDescription
        }
    }
}

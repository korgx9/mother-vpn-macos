import Foundation

extension VPNError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .invalidProfile: L10n.invalidProfile
        case .missingProfile: L10n.missingProfile
        case .activeTunnel: L10n.activeTunnel
        }
    }
}

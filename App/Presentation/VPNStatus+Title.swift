extension VPNStatus {
    var title: String {
        switch self {
        case .unavailable: L10n.noProfile
        case .disconnected: L10n.disconnected
        case .connecting: L10n.connecting
        case .connected: L10n.connected
        case .reconnecting: L10n.reconnecting
        case .disconnecting: L10n.disconnecting
        }
    }
}

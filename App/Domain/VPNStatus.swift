enum VPNStatus {
    case unavailable, disconnected, connecting, connected, reconnecting, disconnecting

    var canImport: Bool { self == .unavailable || self == .disconnected }
}

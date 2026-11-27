import OSLog

enum VPNLog {
    private static let subsystem = "MotherVPN"

    static let app = Logger(subsystem: subsystem, category: "App")
    static let tunnel = Logger(subsystem: subsystem, category: "PacketTunnel")
}

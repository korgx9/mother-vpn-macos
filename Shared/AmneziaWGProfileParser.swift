import Foundation
import WireGuardKit

enum AmneziaWGProfileParser {
    static func parse(_ data: Data) throws -> TunnelConfiguration {
        guard let text = String(data: data, encoding: .utf8) else {
            throw ValidationError.invalidEncoding
        }
        let configuration = try TunnelConfiguration(fromWgQuickConfig: text, called: VPNConfiguration.displayName)
        guard !configuration.peers.isEmpty else { throw ValidationError.noPeers }
        return configuration
    }

    private enum ValidationError: Error {
        case invalidEncoding
        case noPeers
    }
}

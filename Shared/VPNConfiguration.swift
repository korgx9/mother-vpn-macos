import Foundation

enum VPNConfiguration {
    static let displayName = "Mother VPN"
    static let transportName = "AmneziaWG"
    static let profileExtension = "conf"
    static let keychainService = "MotherVPN.AmneziaWG"
    static let keychainGroupInfoKey = "ProfileKeychainGroup"
    static let providerIdentifierInfoKey = "TunnelProviderIdentifier"
    static let tunnelErrorDomain = "MotherVPN.Tunnel"
    static let unresolvedBuildSettingPrefix = "$("

    static func providerIdentifier(in bundle: Bundle = .main) throws -> String {
        guard let identifier = bundle.object(
            forInfoDictionaryKey: providerIdentifierInfoKey
        ) as? String, !identifier.isEmpty,
              !identifier.contains(unresolvedBuildSettingPrefix) else {
            throw ConfigurationError.missingProviderIdentifier
        }
        return identifier
    }

    enum ConfigurationError: LocalizedError {
        case missingProviderIdentifier

        var errorDescription: String? { L10n.providerIdentifierMissing }
    }
}

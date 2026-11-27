import Foundation

enum L10n {
    static var openMainWindow: String { String(localized: "openMainWindow") }
    static var appName: String { String(localized: "appName") }
    static var transportName: String { String(localized: "transportName") }
    static var tunnelStorageFailed: String { String(localized: "tunnelStorageFailed") }
    static var providerIdentifierMissing: String { String(localized: "providerIdentifierMissing") }
    static var noProfile: String { String(localized: "noProfile") }
    static var disconnected: String { String(localized: "disconnected") }
    static var connecting: String { String(localized: "connecting") }
    static var connected: String { String(localized: "connected") }
    static var reconnecting: String { String(localized: "reconnecting") }
    static var disconnecting: String { String(localized: "disconnecting") }
    static var importHint: String { String(localized: "importHint") }
    static var disconnect: String { String(localized: "disconnect") }
    static var cancel: String { String(localized: "cancel") }
    static var connect: String { String(localized: "connect") }
    static var importProfile: String { String(localized: "importProfile") }
    static var replaceProfile: String { String(localized: "replaceProfile") }
    static var retry: String { String(localized: "retry") }
    static var invalidProfile: String { String(localized: "invalidProfile") }
    static var missingProfile: String { String(localized: "missingProfile") }
    static var activeTunnel: String { String(localized: "activeTunnel") }
    static var keychainGroupMissing: String { String(localized: "keychainGroupMissing") }
    static func keychainFailure(_ status: Int32) -> String {
        String(localized: "keychainFailure", defaultValue: "Could not access the VPN profile in Keychain (\(String(status))).")
    }
    static var connectionFailed: String { String(localized: "connectionFailed") }
    static var tunnelProfileMissing: String { String(localized: "tunnelProfileMissing") }
    static var tunnelProfileInvalid: String { String(localized: "tunnelProfileInvalid") }
    static var tunnelStartFailed: String { String(localized: "tunnelStartFailed") }
    static var vpnError: String { String(localized: "vpnError") }
}

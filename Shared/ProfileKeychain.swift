import Foundation
import Security

enum ProfileKeychain {
    static let service = VPNConfiguration.keychainService

    static func accessGroup() throws -> String {
        guard let value = Bundle.main.object(forInfoDictionaryKey: VPNConfiguration.keychainGroupInfoKey) as? String,
              !value.isEmpty, !value.contains(VPNConfiguration.unresolvedBuildSettingPrefix) else { throw StorageError.missingAccessGroup }
        return value
    }

    static func store(_ configuration: Data) throws -> Data {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: UUID().uuidString,
            kSecValueData as String: configuration,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecReturnPersistentRef as String: true
        ]
        query.merge(try commonQuery()) { _, new in new }
        var result: CFTypeRef?
        let status = SecItemAdd(query as CFDictionary, &result)
        guard status == errSecSuccess else { throw StorageError.keychain(status) }
        guard let reference = result as? Data else { throw StorageError.keychain(errSecInternalError) }
        return reference
    }

    static func read(reference: Data) throws -> Data {
        var query = referenceQuery(reference)
        query[kSecReturnData as String] = true

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess else {
            throw StorageError.keychain(status)
        }
        guard let configuration = result as? Data else {
            throw StorageError.keychain(errSecInternalError)
        }
        return configuration
    }

    static func delete(reference: Data) {
        SecItemDelete(referenceQuery(reference) as CFDictionary)
    }

    enum StorageError: LocalizedError {
        case missingAccessGroup
        case keychain(OSStatus)

        var errorDescription: String? {
            switch self {
            case .missingAccessGroup: L10n.keychainGroupMissing
            case .keychain(let status): L10n.keychainFailure(status)
            }
        }
    }
}

private extension ProfileKeychain {
    static func referenceQuery(_ reference: Data) -> [String: Any] {
        [
            kSecValuePersistentRef as String: reference,
            kSecUseDataProtectionKeychain as String: true
        ]
    }

    static func commonQuery() throws -> [String: Any] {
        [
            kSecAttrAccessGroup as String: try accessGroup(),
            kSecUseDataProtectionKeychain as String: true
        ]
    }
}

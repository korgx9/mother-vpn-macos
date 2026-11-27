import Foundation

struct ConfigurationFileReader: VPNProfileReader {
    private static let maximumProfileSize = 65_536

    func read(from url: URL) throws -> VPNProfile {
        let hasSecurityScopedAccess = url.startAccessingSecurityScopedResource()
        defer {
            if hasSecurityScopedAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let configuration = try readConfigurationData(from: url)
        try validate(configuration)

        return VPNProfile(
            name: url.deletingPathExtension().lastPathComponent,
            configuration: configuration
        )
    }
}

private extension ConfigurationFileReader {
    func readConfigurationData(from url: URL) throws -> Data {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }

        // Read one extra byte to distinguish a file at the limit from a larger one.
        let readLimit = Self.maximumProfileSize + 1
        var configuration = Data()

        while configuration.count < readLimit {
            let remainingBytes = readLimit - configuration.count
            guard let chunk = try file.read(upToCount: remainingBytes),
                  !chunk.isEmpty else {
                break
            }
            configuration.append(chunk)
        }

        guard configuration.count <= Self.maximumProfileSize else {
            throw VPNError.invalidProfile
        }
        return configuration
    }

    func validate(_ configuration: Data) throws {
        do {
            _ = try AmneziaWGProfileParser.parse(configuration)
        } catch {
            throw VPNError.invalidProfile
        }
    }
}

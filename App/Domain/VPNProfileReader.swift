import Foundation

protocol VPNProfileReader {
    func read(from url: URL) throws -> VPNProfile
}

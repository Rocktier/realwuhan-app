import Foundation

protocol PackageRepository {
    func downloadPackage(
        from remoteURL: URL,
        to destination: URL,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws
    func verifyChecksum(for fileURL: URL, expected checksum: String?) -> Bool
    func installPackage(from fileURL: URL, for cityId: String) async throws
    func removePackage(for cityId: String)
    func isPackageInstalled(for cityId: String) -> Bool
}

struct DefaultPackageRepository: PackageRepository {
    private let manager: PackageManaging
    private let fileManager: FileManager

    init(
        manager: PackageManaging = PackageManager.shared,
        fileManager: FileManager = .default
    ) {
        self.manager = manager
        self.fileManager = fileManager
    }

    func downloadPackage(
        from remoteURL: URL,
        to destination: URL,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws {
        try await manager.downloadPackage(from: remoteURL, to: destination, progress: progress)
    }

    func verifyChecksum(for fileURL: URL, expected checksum: String?) -> Bool {
        manager.verifyChecksum(for: fileURL, expected: checksum)
    }

    func installPackage(from fileURL: URL, for cityId: String) async throws {
        try await manager.installPackage(from: fileURL, for: cityId)
    }

    func removePackage(for cityId: String) {
        manager.removeInstalledPackage(for: cityId)
    }

    func isPackageInstalled(for cityId: String) -> Bool {
        manager.isPackageInstalled(for: cityId)
    }
}

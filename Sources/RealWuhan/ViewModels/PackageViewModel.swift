import Foundation
import SwiftUI

@MainActor
final class PackageViewModel: ObservableObject {
    @Published var isInstalled = false
    @Published var isDownloading = false
    @Published var downloadProgress: Double = 0
    @Published var downloadLabel = ""
    @Published var errorMessage: String?

    private let repository: PackageRepository
    private let cityId: String

    init(
        repository: PackageRepository = DefaultPackageRepository(),
        cityId: String = "wuhan"
    ) {
        self.repository = repository
        self.cityId = cityId
        self.isInstalled = repository.isPackageInstalled(for: cityId)
    }

    func download(from remoteURL: URL, checksum: String?) async {
        isDownloading = true
        downloadProgress = 0
        downloadLabel = ""
        errorMessage = nil

        do {
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(cityId)-package.zip")
            try await repository.downloadPackage(from: remoteURL, to: tempURL, progress: { [weak self] fraction in
                guard let self else { return }
                Task { @MainActor in
                    self.downloadProgress = min(max(fraction, 0), 1)
                    self.downloadLabel = "Downloading… \(Int(self.downloadProgress * 100))%"
                }
            })
            downloadProgress = 1
            downloadLabel = "Installing…"

            if let checksum, !repository.verifyChecksum(for: tempURL, expected: checksum) {
                errorMessage = "Package checksum mismatch. Please try again."
                isDownloading = false
                return
            }

            try await repository.installPackage(from: tempURL, for: cityId)
            isInstalled = true
            downloadProgress = 0
            downloadLabel = ""
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            isInstalled = repository.isPackageInstalled(for: cityId)
        }

        isDownloading = false
    }

    func remove() async {
        await repository.removePackage(for: cityId)
        isInstalled = false
        errorMessage = nil
    }
}

import Foundation
import CryptoKit

enum PackageManager {
    static func packageDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("city-packages", isDirectory: true)
    }

    static func installedPackageURL(for cityId: String) -> URL {
        packageDirectory().appendingPathComponent("\(cityId).zip")
    }

    static func installedManifestURL(for cityId: String) -> URL {
        packageDirectory().appendingPathComponent("\(cityId)-manifest.json")
    }

    static func extractedDirectory(for cityId: String) -> URL {
        packageDirectory().appendingPathComponent("\(cityId)-extracted", isDirectory: true)
    }

    static func isPackageInstalled(for cityId: String) -> Bool {
        FileManager.default.fileExists(atPath: installedManifestURL(for: cityId).path)
    }

    static func downloadPackage(from url: URL, to destination: URL, progress: @escaping @Sendable (Double) -> Void = { _ in }) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let task = DownloadTask(url: url, destination: destination, progress: progress, completion: { result in
                switch result {
                case .success: continuation.resume()
                case .failure(let error): continuation.resume(throwing: error)
                }
            })
            task.start()
        }
    }

    static func verifyChecksum(for fileURL: URL, expected checksum: String?) -> Bool {
        guard let checksum, checksum.hasPrefix("sha256:") else { return true }
        let expectedHex = String(checksum.dropFirst(7))
        guard let data = try? Data(contentsOf: fileURL) else { return false }
        let hash = Data(SHA256.hash(data: data)).map { String(format: "%02x", $0) }.joined()
        return hash.lowercased() == expectedHex.lowercased()
    }

    static func installPackage(from downloadedFileURL: URL, for cityId: String) async throws {
        let destinationURL = installedPackageURL(for: cityId)
        let workDirectory = extractedDirectory(for: cityId)
        if FileManager.default.fileExists(atPath: workDirectory.path) {
            try FileManager.default.removeItem(at: workDirectory)
        }
        try FileManager.default.createDirectory(at: workDirectory, withIntermediateDirectories: true)

        guard FileManager.default.fileExists(atPath: downloadedFileURL.path) else {
            throw NSError(domain: "PackageManager", code: 3, userInfo: [NSLocalizedDescriptionKey: "Downloaded package file is missing."])
        }

        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try FileManager.default.removeItem(at: destinationURL)
        }
        try FileManager.default.copyItem(at: downloadedFileURL, to: destinationURL)

        let installedManifestURL = installedManifestURL(for: cityId)
        try FileManager.default.createDirectory(at: installedManifestURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let packageSummary = CityPackageSummary(
            id: cityId,
            cityName: "",
            version: "",
            sizeMB: 0,
            required: false,
            downloadURL: destinationURL,
            checksum: nil,
            changelog: []
        )
        try JSONEncoder().encode(packageSummary).write(to: installedManifestURL, options: .atomic)
    }

    static func removeInstalledPackage(for cityId: String) {
        let urls = [
            installedPackageURL(for: cityId),
            installedManifestURL(for: cityId),
            extractedDirectory(for: cityId)
        ]
        for url in urls where FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.removeItem(at: url)
        }
    }
}

// MARK: - Download task with progress

private final class DownloadTask: NSObject, URLSessionDownloadDelegate {
    private let url: URL
    private let destination: URL
    private let progress: @Sendable (Double) -> Void
    private let completion: (Result<Void, Error>) -> Void
    private var session: URLSession?

    init(url: URL, destination: URL, progress: @escaping @Sendable (Double) -> Void, completion: @escaping (Result<Void, Error>) -> Void) {
        self.url = url
        self.destination = destination
        self.progress = progress
        self.completion = completion
    }

    func start() {
        let config = URLSessionConfiguration.default
        let session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        self.session = session
        let task = session.downloadTask(with: url)
        task.resume()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        let fraction = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        progress(fraction)
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        do {
            try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.moveItem(at: location, to: destination)
            progress(1)
            completion(.success(()))
        } catch {
            completion(.failure(error))
        }
        session.invalidateAndCancel()
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error {
            completion(.failure(error))
            session.invalidateAndCancel()
        }
    }
}

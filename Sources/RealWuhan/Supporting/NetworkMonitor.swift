import Network
import SwiftUI

protocol NetworkMonitoring: ObservableObject {
    var isOnline: Bool { get }
    func start()
    func stop()
}

final class NetworkMonitor: NetworkMonitoring, @unchecked Sendable {
    static let shared = NetworkMonitor()
    private let monitor: NWPathMonitor
    private let queue: DispatchQueue

    init(
        monitor: NWPathMonitor = NWPathMonitor(),
        queue: DispatchQueue = DispatchQueue(label: "pocketwuhan.network-monitor")
    ) {
        self.monitor = monitor
        self.queue = queue
    }

    @Published var isOnline: Bool = false

    func start() {
        monitor.pathUpdateHandler = { [weak self] path in
            let online = path.status == .satisfied
            Task { @MainActor in
                self?.isOnline = online
            }
        }
        monitor.start(queue: queue)
    }

    func stop() {
        monitor.cancel()
    }
}

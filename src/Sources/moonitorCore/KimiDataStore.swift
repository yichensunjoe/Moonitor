import Foundation
import Combine

/// UI-facing store. Reloads off the main thread; publishes a `Snapshot` on the main thread.
public final class KimiDataStore: ObservableObject {
    @Published public private(set) var snapshot: Snapshot = Snapshot()

    public init() {}

    public func reload() {
        DispatchQueue.global(qos: .userInitiated).async {
            let snap = KimiScanner.scan()
            DispatchQueue.main.async { self.snapshot = snap }
        }
    }
}

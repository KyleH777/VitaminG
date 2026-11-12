import SwiftData
import Foundation
import Observation
import os

// MARK: - PersistenceBootstrap

/// Owns ModelContainer creation at launch so a failure is recoverable instead of fatal.
///
/// - On failure: logs via VGLog (domain/code/type public, description private — SwiftData
///   errors can contain store paths) and moves to `.failed`. The app shows StoreLoadErrorView.
/// - `retry()` only re-attempts opening the store. It NEVER deletes, resets, or recreates the
///   user's data, and never falls back to an in-memory store (an empty app would read as
///   data loss, and anything entered there would vanish).
/// - `onReady` runs exactly once, on the first successful load (launch or a later retry), for
///   container-dependent setup such as the Watch check-in relay.
@MainActor
@Observable
final class PersistenceBootstrap {

    enum State {
        case ready(ModelContainer)
        case failed
    }

    private(set) var state: State = .failed

    @ObservationIgnored private let makeContainer: @MainActor () throws -> ModelContainer
    @ObservationIgnored private let onReady: @MainActor (ModelContainer) -> Void
    @ObservationIgnored private var didRunOnReady = false

    init(
        makeContainer: @escaping @MainActor () throws -> ModelContainer = { try ModelContainerFactory.makeContainer() },
        onReady: @escaping @MainActor (ModelContainer) -> Void = { _ in }
    ) {
        self.makeContainer = makeContainer
        self.onReady = onReady
        load()
    }

    /// The container when loaded, else nil.
    var container: ModelContainer? {
        if case .ready(let container) = state { return container }
        return nil
    }

    /// Re-attempts opening the existing store. No-op once loaded.
    func retry() {
        guard container == nil else { return }
        load()
    }

    private func load() {
        do {
            let container = try makeContainer()
            state = .ready(container)
            if !didRunOnReady {
                didRunOnReady = true
                onReady(container)
            }
        } catch {
            let nsError = error as NSError
            VGLog.general.error("""
                ModelContainer load failed: domain=\(nsError.domain, privacy: .public) \
                code=\(nsError.code, privacy: .public) \
                type=\(String(describing: type(of: error)), privacy: .public) \
                detail=\(String(describing: error), privacy: .private)
                """)
            state = .failed
        }
    }
}

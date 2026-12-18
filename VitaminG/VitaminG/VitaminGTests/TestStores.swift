import SwiftData

/// Keeps in-memory stores alive for the whole test run.
///
/// GoalViewModel starts fire-and-forget Tasks that still hold Goal objects after a test ends.
/// Releasing the container first is a SwiftData fatal error that kills the test process and
/// shows up as a failure in whichever test happens to be running.
@MainActor
enum TestStores {
    private static var containers: [ModelContainer] = []
    static func keepAlive(_ container: ModelContainer) { containers.append(container) }
}

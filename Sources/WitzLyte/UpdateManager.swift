import Foundation
import Sparkle

/// Owns the Sparkle updater. Safe to use when running as a bare executable
/// (e.g. `swift run`) — Sparkle only starts when the app is a real bundle.
final class UpdateManager {
    static let shared = UpdateManager()

    private var controller: SPUStandardUpdaterController?

    var updater: SPUUpdater? { controller?.updater }

    /// True when Sparkle can run (the app is a proper .app bundle).
    var isAvailable: Bool { controller != nil }

    private init() {
        // Sparkle requires a bundled app with an Info.plist; skip in dev runs.
        guard Bundle.main.bundleIdentifier != nil,
              Bundle.main.bundleURL.pathExtension == "app" else { return }
        controller = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
    }

    func checkForUpdates() {
        controller?.checkForUpdates(nil)
    }

    var automaticallyChecksForUpdates: Bool {
        get { updater?.automaticallyChecksForUpdates ?? false }
        set { updater?.automaticallyChecksForUpdates = newValue }
    }
}

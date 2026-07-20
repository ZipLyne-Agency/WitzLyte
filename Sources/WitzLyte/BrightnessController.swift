import Cocoa

extension Notification.Name {
    static let witzLyteStateChanged = Notification.Name("WitzLyteStateChanged")
}

final class BrightnessController {
    static let identityIntensity = IntensityPolicy.identity
    static let minIntensity: CGFloat = 0.2

    private(set) var isEnabled = false
    private(set) var intensity: CGFloat = BrightnessController.identityIntensity
    private var overlays: [OverlayWindow] = []

    private var autoOffTimer: Timer?
    private(set) var autoOffMinutes: Int = Settings.shared.autoOffMinutes

    var onStateChange: (() -> Void)?

    init() {
        intensity = normalizedIntensity(CGFloat(Settings.shared.intensity))
        Settings.shared.intensity = Double(intensity)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        // Overlays are bound to a single Space (see OverlayWindow), so when the
        // user switches desktops we must rebuild them onto the now-active Space.
        // Without this the new Space stays unboosted; this is also what keeps
        // the overlay out of the Space-switch transition that caused the
        // full-white-screen flash.
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(activeSpaceChanged),
            name: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil
        )
    }

    @objc private func screensChanged() {
        if isEnabled { rebuildOverlays() }
        notifyStateChange()
    }

    @objc private func activeSpaceChanged() {
        if isEnabled { rebuildOverlays() }
    }

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        isEnabled = enabled
        if enabled {
            rebuildOverlays()
            if autoOffMinutes > 0 { scheduleAutoOff(minutes: autoOffMinutes) }
        } else {
            overlays.forEach { $0.orderOut(nil) }
            overlays.removeAll()
            autoOffTimer?.invalidate()
            autoOffTimer = nil
        }
        notifyStateChange()
    }

    func setIntensity(_ value: CGFloat) {
        let clamped = normalizedIntensity(value)
        intensity = clamped
        Settings.shared.intensity = Double(clamped)
        overlays.forEach { $0.setIntensity(clamped) }
        notifyStateChange()
    }

    private func notifyStateChange() {
        onStateChange?()
        NotificationCenter.default.post(name: .witzLyteStateChanged, object: self)
    }

    func maxHeadroom() -> CGFloat {
        let values = NSScreen.screens.flatMap {
            [$0.maximumExtendedDynamicRangeColorComponentValue,
             $0.maximumPotentialExtendedDynamicRangeColorComponentValue]
        }
        return IntensityPolicy.maximumHeadroom(from: values)
    }

    /// Rough nit estimate: SDR white ≈ 500 nits.
    var estimatedNits: Int { Int(Double(intensity) * 500) }

    /// "+60%" for v>1, "−40%" for v<1, "Normal" for v≈1
    var relativeLabel: String {
        let delta = Double(intensity) - 1.0
        if abs(delta) < 0.02 { return "Normal" }
        let pct = Int(round(delta * 100))
        return pct > 0 ? "+\(pct)%" : "\(pct)%"
    }

    private func rebuildOverlays() {
        overlays.forEach { $0.orderOut(nil) }
        intensity = normalizedIntensity(intensity)
        Settings.shared.intensity = Double(intensity)
        overlays = NSScreen.screens.map { OverlayWindow(screen: $0, intensity: intensity) }
        overlays.forEach { $0.orderFrontRegardless() }
    }

    private func normalizedIntensity(_ value: CGFloat) -> CGFloat {
        IntensityPolicy.normalized(
            value,
            minimum: Self.minIntensity,
            maximum: maxHeadroom()
        )
    }

    func scheduleAutoOff(minutes: Int) {
        autoOffTimer?.invalidate()
        autoOffTimer = nil
        autoOffMinutes = minutes
        Settings.shared.autoOffMinutes = minutes
        guard minutes > 0, isEnabled else { return }
        let t = Timer(timeInterval: TimeInterval(minutes * 60), repeats: false) { [weak self] _ in
            self?.setEnabled(false)
        }
        RunLoop.main.add(t, forMode: .common)
        autoOffTimer = t
        notifyStateChange()
    }

    func cancelAutoOff() {
        autoOffTimer?.invalidate()
        autoOffTimer = nil
    }
}

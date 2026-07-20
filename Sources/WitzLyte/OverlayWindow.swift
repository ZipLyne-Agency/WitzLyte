import Cocoa

final class OverlayWindow: NSWindow {
    private let metalView: EDRMetalView
    private let maximumIntensity: CGFloat

    init(screen: NSScreen, intensity: CGFloat) {
        maximumIntensity = IntensityPolicy.maximumHeadroom(from: [
            screen.maximumExtendedDynamicRangeColorComponentValue,
            screen.maximumPotentialExtendedDynamicRangeColorComponentValue
        ])
        self.metalView = EDRMetalView(frame: NSRect(origin: .zero, size: screen.frame.size))
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        setFrame(screen.frame, display: false)
        contentView = metalView
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .screenSaver
        hidesOnDeactivate = false
        animationBehavior = .none
        ignoresMouseEvents = true
        isMovable = false
        isMovableByWindowBackground = false
        isReleasedWhenClosed = false
        // NOTE: deliberately NOT .canJoinAllSpaces / .stationary.
        // An all-Spaces overlay is pulled into the WindowServer's Space-switch
        // transition compositor, which does not honor the layer's
        // multiplyBlendMode compositing filter. With the filter dropped, the
        // opaque white EDR layer composites normally and blasts the whole
        // screen white during every desktop swipe. Keeping the overlay bound to
        // a single Space (and rebuilding it on activeSpaceDidChange) keeps it
        // out of the transition, so the boost cleanly re-applies per Space with
        // no white flash.
        collectionBehavior = [
            .ignoresCycle,
            .fullScreenAuxiliary
        ]
        sharingType = .none
        setIntensity(intensity)
    }

    func setIntensity(_ value: CGFloat) {
        metalView.setIntensity(
            IntensityPolicy.normalized(
                value,
                minimum: BrightnessController.minIntensity,
                maximum: maximumIntensity
            )
        )
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

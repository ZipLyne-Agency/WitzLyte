import SwiftUI
import ServiceManagement
import Sparkle

// MARK: - Observable bridge

/// Bridges BrightnessController + Settings into SwiftUI.
final class DashboardModel: ObservableObject {
    let controller: BrightnessController

    @Published var isEnabled: Bool
    @Published var intensity: Double
    @Published var enabledOnLaunch: Bool
    @Published var launchAtLogin: Bool
    @Published var disableOnBattery: Bool
    @Published var batteryThreshold: Double
    @Published var disableOnThermal: Bool
    @Published var autoOffMinutes: Int
    @Published var autoUpdates: Bool

    private var observer: NSObjectProtocol?

    init(controller: BrightnessController) {
        self.controller = controller
        isEnabled = controller.isEnabled
        intensity = Double(controller.intensity)
        enabledOnLaunch = Settings.shared.enabledOnLaunch
        launchAtLogin = LoginItem.isEnabled
        disableOnBattery = Settings.shared.disableOnBattery
        batteryThreshold = Double(Settings.shared.batteryThreshold)
        disableOnThermal = Settings.shared.disableOnThermalCritical
        autoOffMinutes = controller.autoOffMinutes
        autoUpdates = UpdateManager.shared.automaticallyChecksForUpdates

        observer = NotificationCenter.default.addObserver(
            forName: .witzLyteStateChanged, object: nil, queue: .main
        ) { [weak self] _ in self?.sync() }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    private func sync() {
        if isEnabled != controller.isEnabled { isEnabled = controller.isEnabled }
        let current = Double(controller.intensity)
        if abs(intensity - current) > 0.001 { intensity = current }
        if autoOffMinutes != controller.autoOffMinutes { autoOffMinutes = controller.autoOffMinutes }
    }

    var maxHeadroom: Double { Double(controller.maxHeadroom()) }
    var relativeLabel: String { controller.relativeLabel }
    var estimatedNits: Int { controller.estimatedNits }

    var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
        return "\(v) (\(b))"
    }
}

// MARK: - Dashboard view

struct DashboardView: View {
    @ObservedObject var model: DashboardModel

    private let autoOffOptions: [(String, Int)] = [
        ("Off", 0), ("15 minutes", 15), ("30 minutes", 30), ("1 hour", 60), ("2 hours", 120)
    ]

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    Image(systemName: model.isEnabled ? "sun.max.fill" : "sun.max")
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(model.isEnabled ? .yellow : .secondary)
                        .frame(width: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Witz Lyte")
                            .font(.title2.weight(.semibold))
                        Text(model.isEnabled
                             ? "\(model.relativeLabel) · ~\(model.estimatedNits) nits"
                             : "Overlay off — display at system brightness")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: $model.isEnabled)
                        .toggleStyle(.switch)
                        .controlSize(.large)
                        .labelsHidden()
                        .onChange(of: model.isEnabled) { _, on in
                            model.controller.setEnabled(on)
                        }
                }
                .padding(.vertical, 6)
            }

            Section("Brightness") {
                VStack(spacing: 6) {
                    Slider(value: $model.intensity,
                           in: Double(BrightnessController.minIntensity)...model.maxHeadroom) {
                        Text("Intensity")
                    } minimumValueLabel: {
                        Image(systemName: "moon.fill").foregroundStyle(.secondary)
                    } maximumValueLabel: {
                        Image(systemName: "sun.max.fill").foregroundStyle(.secondary)
                    }
                    .onChange(of: model.intensity) { _, v in
                        model.controller.setIntensity(CGFloat(v))
                    }
                    HStack {
                        Text("Dim below the OS floor — boost into XDR headroom")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                        Spacer()
                        Text(model.relativeLabel)
                            .font(.caption.monospacedDigit().weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
                Button("Reset to Normal") {
                    model.controller.setIntensity(BrightnessController.identityIntensity)
                }
            }

            Section("Automation") {
                Picker("Auto-off timer", selection: $model.autoOffMinutes) {
                    ForEach(autoOffOptions, id: \.1) { title, minutes in
                        Text(title).tag(minutes)
                    }
                }
                .onChange(of: model.autoOffMinutes) { _, minutes in
                    model.controller.scheduleAutoOff(minutes: minutes)
                }

                Toggle("Enable overlay on launch", isOn: $model.enabledOnLaunch)
                    .onChange(of: model.enabledOnLaunch) { _, v in
                        Settings.shared.enabledOnLaunch = v
                    }

                Toggle("Launch at login", isOn: $model.launchAtLogin)
                    .onChange(of: model.launchAtLogin) { _, v in
                        if !LoginItem.set(enabled: v) {
                            model.launchAtLogin = LoginItem.isEnabled
                        }
                    }
            }

            Section("Power & Thermals") {
                Toggle("Disable on battery power", isOn: $model.disableOnBattery)
                    .onChange(of: model.disableOnBattery) { _, v in
                        Settings.shared.disableOnBattery = v
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Slider(value: $model.batteryThreshold, in: 5...50, step: 5) {
                        Text("Always off below \(Int(model.batteryThreshold))% battery")
                    }
                    .onChange(of: model.batteryThreshold) { _, v in
                        Settings.shared.batteryThreshold = Int(v)
                    }
                    Text("Even with the battery toggle off, the overlay shuts down under \(Int(model.batteryThreshold))% charge to protect battery life.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                Toggle("Disable on thermal warning", isOn: $model.disableOnThermal)
                    .onChange(of: model.disableOnThermal) { _, v in
                        Settings.shared.disableOnThermalCritical = v
                    }
            }

            Section("Updates") {
                LabeledContent("Version", value: model.appVersion)
                if UpdateManager.shared.isAvailable {
                    Toggle("Check for updates automatically", isOn: $model.autoUpdates)
                        .onChange(of: model.autoUpdates) { _, v in
                            UpdateManager.shared.automaticallyChecksForUpdates = v
                        }
                    Button("Check for Updates…") {
                        UpdateManager.shared.checkForUpdates()
                    }
                } else {
                    Text("Updates are available in the packaged app.")
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                HStack {
                    Link("ZipLyne", destination: URL(string: "https://ziplyne.agency")!)
                    Spacer()
                    Link("GitHub", destination: URL(string: "https://github.com/ZipLyne-Agency/WitzLyte")!)
                    Spacer()
                    Link("Report an Issue", destination: URL(string: "https://github.com/ZipLyne-Agency/WitzLyte/issues")!)
                }
                .font(.callout)
            } footer: {
                Text("Free & open source · MIT License · Crafted by ZipLyne")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 2)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .frame(minHeight: 620)
    }
}

// MARK: - Window controller

@MainActor
enum DashboardWindow {
    private static var window: NSWindow?

    static func show(controller: BrightnessController) {
        if let window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate()
            return
        }
        let model = DashboardModel(controller: controller)
        let hosting = NSHostingController(rootView: DashboardView(model: model))
        let w = NSWindow(contentViewController: hosting)
        w.title = "Witz Lyte Dashboard"
        w.styleMask = [.titled, .closable, .miniaturizable]
        w.titlebarAppearsTransparent = false
        w.isReleasedWhenClosed = false
        w.center()
        window = w
        w.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }
}

// MARK: - Login item helper

enum LoginItem {
    static var isEnabled: Bool {
        ServiceManagement.SMAppService.mainApp.status == .enabled
    }

    /// Returns false (and shows an alert) when registration fails.
    @discardableResult
    static func set(enabled: Bool) -> Bool {
        do {
            if enabled {
                try ServiceManagement.SMAppService.mainApp.register()
            } else {
                try ServiceManagement.SMAppService.mainApp.unregister()
            }
            return true
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't update login item"
            alert.informativeText = error.localizedDescription
            alert.runModal()
            return false
        }
    }
}

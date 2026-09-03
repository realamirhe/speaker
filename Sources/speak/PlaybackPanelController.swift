@preconcurrency import AppKit
import Foundation
import SpeakCore

@MainActor
final class PlaybackPanelController: NSObject, NSWindowDelegate {
    private let driver: SpeechDriver
    private let panel: NSPanel
    private let rateControl: NSSegmentedControl
    private let pauseButton: NSButton
    private var isFinishing = false
    private(set) var succeeded = false

    init(driver: SpeechDriver, initialRate: Double) {
        self.driver = driver
        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 390, height: 128),
            styleMask: [.titled, .closable, .utilityWindow],
            backing: .buffered,
            defer: false
        )
        rateControl = NSSegmentedControl(
            labels: ["1×", "1.25×", "1.5×", "2×"],
            trackingMode: .selectOne,
            target: nil,
            action: nil
        )
        pauseButton = NSButton(title: "مکث", target: nil, action: nil)
        super.init()

        configurePanel(initialRate: initialRate)
    }

    func start(segments: [SpeechSegment], rate: Double, debug: Bool) throws {
        panel.center()
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        try driver.speak(segments, rateMultiplier: rate, debug: debug) { [weak self] success in
            Task { @MainActor in
                self?.finish(success: success)
            }
        }
    }

    func windowWillClose(_ notification: Notification) {
        guard !isFinishing else { return }
        driver.stop()
        finish(success: true)
    }

    private func configurePanel(initialRate: Double) {
        panel.title = "Speak"
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.delegate = self

        let title = NSTextField(labelWithString: "در حال خواندن متن")
        title.alignment = .center
        title.font = .systemFont(ofSize: 15, weight: .semibold)

        let rateLabel = NSTextField(labelWithString: "سرعت")
        rateLabel.alignment = .right

        rateControl.target = self
        rateControl.action = #selector(rateChanged)
        rateControl.setAccessibilityLabel("سرعت پخش")
        rateControl.selectedSegment = Self.index(for: initialRate)

        pauseButton.target = self
        pauseButton.action = #selector(togglePause)
        pauseButton.setAccessibilityLabel("مکث یا ادامهٔ پخش")

        let stopButton = NSButton(title: "توقف", target: self, action: #selector(stopPlayback))
        stopButton.setAccessibilityLabel("توقف پخش")

        let rateRow = NSStackView(views: [rateLabel, rateControl])
        rateRow.orientation = .horizontal
        rateRow.spacing = 10
        rateRow.alignment = .centerY

        let buttons = NSStackView(views: [pauseButton, stopButton])
        buttons.orientation = .horizontal
        buttons.spacing = 10
        buttons.alignment = .centerY
        buttons.distribution = .fillEqually

        let content = NSStackView(views: [title, rateRow, buttons])
        content.orientation = .vertical
        content.spacing = 12
        content.edgeInsets = NSEdgeInsets(top: 14, left: 16, bottom: 14, right: 16)
        content.translatesAutoresizingMaskIntoConstraints = false

        let contentView = NSView()
        contentView.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            content.topAnchor.constraint(equalTo: contentView.topAnchor),
            content.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
        panel.contentView = contentView
    }

    @objc private func rateChanged() {
        let rate = Self.rates[rateControl.selectedSegment]
        UserDefaults.standard.set(rate, forKey: "Speak.playbackRate")
        driver.setRateMultiplier(rate)
    }

    @objc private func togglePause() {
        let paused = driver.togglePause()
        pauseButton.title = paused ? "ادامه" : "مکث"
    }

    @objc private func stopPlayback() {
        driver.stop()
        finish(success: true)
    }

    private func finish(success: Bool) {
        guard !isFinishing else { return }
        isFinishing = true
        succeeded = success
        panel.orderOut(nil)
        NSApp.stop(nil)

        // `stop(_:)` only takes effect after the application receives another
        // event. Speech completion may arrive while the event queue is empty,
        // so wake the run loop explicitly and let `NSApplication.run()` return.
        if let wakeEvent = NSEvent.otherEvent(
            with: .applicationDefined,
            location: .zero,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: 0,
            context: nil,
            subtype: 0,
            data1: 0,
            data2: 0
        ) {
            NSApp.postEvent(wakeEvent, atStart: false)
        }
    }

    private static let rates = [1.0, 1.25, 1.5, 2.0]

    private static func index(for rate: Double) -> Int {
        rates.enumerated().min(by: {
            abs($0.element - rate) < abs($1.element - rate)
        })?.offset ?? 0
    }
}

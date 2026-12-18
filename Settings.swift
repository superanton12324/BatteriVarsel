import AppKit

// MARK: - Stored settings

enum Settings {
    static let scaleRange = 0.5...1.5

    /// Size of the popup and the figure, where 1 is the normal size.
    static var scale: Double {
        get {
            let saved = UserDefaults.standard.double(forKey: "popupScale")
            return saved == 0 ? 1 : min(max(saved, scaleRange.lowerBound), scaleRange.upperBound)
        }
        set { UserDefaults.standard.set(newValue, forKey: "popupScale") }
    }

    /// The app's own glass amount, from 0 (clear) to 1 (frosted). Nil means it follows macOS.
    static var glassTint: Double? {
        get { (UserDefaults.standard.object(forKey: "glassTint") as? NSNumber).map { min(max($0.doubleValue, 0), 1) } }
        set { UserDefaults.standard.set(newValue, forKey: "glassTint") }
    }
}

// MARK: - Settings window

final class SettingsWindow: NSObject {
    static let shared = SettingsWindow()

    private var window: NSWindow?
    private let slider = NSSlider()
    private let value = NSTextField(labelWithString: "")
    private let glassSlider = NSSlider()
    private let followSystem = NSButton(checkboxWithTitle: "Følg Liquid Glass i macOS", target: nil, action: nil)

    func show() {
        if window == nil {
            let window = NSWindow(contentViewController: makeController())
            window.title = "Indstillinger"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        refresh()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func makeController() -> NSViewController {
        slider.minValue = Settings.scaleRange.lowerBound * 100
        slider.maxValue = Settings.scaleRange.upperBound * 100
        slider.numberOfTickMarks = 11
        slider.allowsTickMarkValuesOnly = true
        slider.target = self
        slider.action = #selector(sliderMoved)
        slider.setAccessibilityLabel("Størrelse på popup")
        slider.widthAnchor.constraint(equalToConstant: 260).isActive = true

        value.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        value.alignment = .right
        value.widthAnchor.constraint(equalToConstant: 48).isActive = true

        let row = NSStackView(views: [NSTextField(labelWithString: "Størrelse:"), slider, value])
        row.spacing = 10

        let hint = NSTextField(labelWithString: "Ændrer både popup'en og figuren.")
        hint.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        hint.textColor = .secondaryLabelColor

        let buttons = NSStackView(views: [
            NSButton(title: "Vis eksempel", target: self, action: #selector(preview)),
            NSButton(title: "Nulstil", target: self, action: #selector(reset)),
        ])

        let stack = NSStackView(views: [row, hint])
        if #available(macOS 26.0, *) {
            let divider = NSBox()
            divider.boxType = .separator
            glassSlider.minValue = 0
            glassSlider.maxValue = 1
            glassSlider.target = self
            glassSlider.action = #selector(glassMoved)
            glassSlider.setAccessibilityLabel("Liquid Glass, fra klar til mat")
            glassSlider.widthAnchor.constraint(equalToConstant: 210).isActive = true
            followSystem.target = self
            followSystem.action = #selector(followChanged)

            let ends = ["Klar", "Mat"].map { text -> NSTextField in
                let label = NSTextField(labelWithString: text)
                label.textColor = .secondaryLabelColor
                return label
            }
            let glass = NSStackView(views: [NSTextField(labelWithString: "Liquid Glass:"), ends[0], glassSlider, ends[1]])
            glass.spacing = 10
            let follow = NSStackView(views: [
                followSystem, NSButton(title: "Åbn Udseende…", target: self, action: #selector(openAppearance)),
            ])
            follow.spacing = 10
            [divider, glass, follow].forEach(stack.addArrangedSubview)
            divider.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        stack.addArrangedSubview(buttons)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        refresh()

        let controller = NSViewController()
        let content = NSView()
        content.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            row.trailingAnchor.constraint(lessThanOrEqualTo: stack.trailingAnchor),
        ])
        controller.view = content
        return controller
    }

    private func refresh() {
        let percent = (Settings.scale * 100).rounded()
        slider.doubleValue = percent
        value.stringValue = "\(Int(percent)) %"
        glassSlider.doubleValue = GlassLook.tint
        followSystem.state = Settings.glassTint == nil ? .on : .off
    }

    @objc private func sliderMoved() {
        Settings.scale = slider.doubleValue.rounded() / 100
        refresh()
        // Shows the new size when the slider is released, not at every step on the way.
        if NSApp.currentEvent?.type != .leftMouseDragged { preview() }
    }

    /// Moving the slider takes over from macOS, like the checkbox shows.
    @objc private func glassMoved() {
        Settings.glassTint = glassSlider.doubleValue
        refresh()
        if NSApp.currentEvent?.type != .leftMouseDragged { preview() }
    }

    @objc private func followChanged() {
        Settings.glassTint = followSystem.state == .on ? nil : GlassLook.tint
        refresh()
        preview()
    }

    @objc private func openAppearance() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Appearance-Settings.extension")!)
    }

    @objc private func preview() {
        PopupController.shared.show(from: 40, to: 35, drop: 5)
    }

    @objc private func reset() {
        Settings.scale = 1
        Settings.glassTint = nil
        refresh()
        preview()
    }
}

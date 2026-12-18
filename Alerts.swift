import AppKit
import IOKit.ps

/// The battery levels that get a popup: every 5 % down to 20, every 2 % down to 10, then every 1 %.
enum AlertLevels {
    static func step(below percent: Int) -> Int { percent > 20 ? 5 : percent > 10 ? 2 : 1 }

    /// 95, 90 … 20, 18, 16 … 10, 9, 8 … 1.
    static let all: [Int] = {
        var levels: [Int] = [], level = 100
        while level > 1 {
            level -= step(below: level)
            levels.append(level)
        }
        return levels
    }()

    /// The lowest level passed when the battery went from `before` to `now`, if any.
    static func crossed(from before: Int, to now: Int) -> Int? {
        all.last { $0 < before && $0 >= now }
    }

    /// The level just above, so 90 gives 95 and 18 gives 20.
    static func above(_ level: Int) -> Int {
        all.last { $0 > level } ?? 100
    }
}

/// Whether someone is in front of the screen right now.
enum Presence {
    static var someoneIsLooking: Bool {
        if CGDisplayIsAsleep(CGMainDisplayID()) != 0 { return false }
        if let session = CGSessionCopyCurrentDictionary() as? [String: Any],
           session["CGSSessionScreenIsLocked"] as? Bool == true { return false }
        let anyInput = CGEventType(rawValue: ~0)!
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput) < 60
    }
}

/// Watches the battery and shows a popup each time it passes one of the alert levels.
/// A popup nobody would see waits until the screen is on, unlocked and in use.
final class BatteryMonitor {
    static let shared = BatteryMonitor()

    var read: () -> BatteryReading? = readBattery
    var isLooking: () -> Bool = { Presence.someoneIsLooking }
    var show: (_ from: Int, _ to: Int) -> Void = { from, to in
        PopupController.shared.show(from: from, to: to, drop: from - to)
    }

    var showCharge: (_ percent: Int) -> Void = { PopupController.shared.showCharging(percent: $0) }

    private(set) var pending: (from: Int, to: Int)?
    private var wasOnBattery: Bool?
    private var last: Int?
    /// The lowest level already warned about, so a battery that wobbles 31, 30, 31, 30 warns once.
    private var warned = 101
    private var waitTimer: Timer?
    private var started = false

    func tick() {
        guard let reading = read() else { return }

        // The charger just went in. Only worth showing if someone sees it.
        if wasOnBattery == true && !reading.onBattery && isLooking() { showCharge(reading.percent) }
        wasOnBattery = reading.onBattery

        // Plugged in: nothing to warn about, and counting starts over when unplugged.
        guard reading.onBattery else {
            last = nil
            warned = 101
            pending = nil
            stopWaiting()
            return
        }

        defer { last = reading.percent }
        guard let before = last, reading.percent < before,
              let level = AlertLevels.crossed(from: min(before, warned), to: reading.percent)
        else { return }

        // The popup shows round levels, and levels passed while waiting fold into one popup.
        warned = level
        pending = (pending?.from ?? AlertLevels.above(level), level)
        showWhenSeen()
    }

    func showWhenSeen() {
        guard let waiting = pending else { return }
        guard isLooking() else {
            if waitTimer == nil {
                let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in self?.showWhenSeen() }
                timer.tolerance = 2
                RunLoop.main.add(timer, forMode: .common)
                waitTimer = timer
            }
            return
        }
        stopWaiting()
        pending = nil
        show(waiting.from, waiting.to)
    }

    private func stopWaiting() {
        waitTimer?.invalidate()
        waitTimer = nil
    }

    /// macOS calls back whenever the battery changes, so the app needs no fast polling.
    func start() {
        guard !started else { return }
        started = true
        tick()

        let source = IOPSNotificationCreateRunLoopSource({ _ in BatteryMonitor.shared.tick() }, nil)
        if let source = source?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
        }

        // A slow backup check in case a change notice is missed.
        let backup = Timer(timeInterval: 120, repeats: true) { [weak self] _ in self?.tick() }
        backup.tolerance = 30
        RunLoop.main.add(backup, forMode: .common)

        // Wake and unlock show a waiting popup right away instead of at the next check.
        let later = { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self?.tick()
                self?.showWhenSeen()
            }
        }
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { _ in later() }
        workspace.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in later() }
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.screenIsUnlocked"), object: nil, queue: .main) { _ in later() }
    }
}

/// Saves power on the animation when the battery is low or Low Power Mode is on.
enum PowerSaving {
    static var isOn: Bool {
        if ProcessInfo.processInfo.isLowPowerModeEnabled { return true }
        guard let reading = readBattery(), reading.onBattery else { return false }
        return reading.percent <= 20
    }

    static var framesPerSecond: Double { isOn ? 30 : 60 }
}

/// Picks animations like cards from a shuffled deck: every one is shown once before any comes back.
/// The deck is saved, so a restart does not bring back ones already seen.
enum ShuffleBag {
    static func next<T: RawRepresentable>(_ name: String, from all: [T]) -> T? where T.RawValue == String {
        let defaults = UserDefaults.standard
        let key = "deck." + name
        var deck = (defaults.stringArray(forKey: key) ?? []).compactMap(T.init(rawValue:))
        if deck.isEmpty {
            deck = all.shuffled()
            // The first card of a new deck is never the last card of the old one.
            if let last = defaults.string(forKey: key + ".last"), deck.count > 1, deck.first?.rawValue == last {
                deck.swapAt(0, deck.count - 1)
            }
        }
        let pick = deck.removeFirst()
        defaults.set(deck.map(\.rawValue), forKey: key)
        defaults.set(pick.rawValue, forKey: key + ".last")
        return pick
    }
}

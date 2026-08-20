import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var petController: PetController?
    private var statusItem: NSStatusItem?
    private var pauseItem: NSMenuItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let controller = PetController()
        petController = controller
        controller.start()
        installMenuBarItem()
    }

    private func installMenuBarItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "∞"
        item.button?.font = .systemFont(ofSize: 18, weight: .semibold)
        item.button?.toolTip = "Capivara Möbius"

        let menu = NSMenu()
        menu.addItem(withTitle: "Chamar a capivara", action: #selector(callPet), keyEquivalent: "c").target = self
        menu.addItem(withTitle: "Fazer carinho", action: #selector(pet), keyEquivalent: "k").target = self

        let pause = menu.addItem(withTitle: "Pausar perseguição", action: #selector(togglePause), keyEquivalent: "p")
        pause.target = self
        pauseItem = pause

        menu.addItem(.separator())
        menu.addItem(withTitle: "Sair da Capivara Möbius", action: #selector(quit), keyEquivalent: "q").target = self
        item.menu = menu
        statusItem = item
    }

    @objc private func callPet() {
        petController?.callToCursor()
    }

    @objc private func pet() {
        petController?.giveAffection()
    }

    @objc private func togglePause() {
        guard let controller = petController else { return }
        controller.isPaused.toggle()
        pauseItem?.title = controller.isPaused ? "Retomar perseguição" : "Pausar perseguição"
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

@MainActor
final class PetController {
    private let windowSize = NSSize(width: 106, height: 104)
    private let petView: SpritePetView
    private let window: NSWindow
    private var timer: Timer?
    private var position = CGPoint.zero
    private var lastTick = ProcessInfo.processInfo.systemUptime
    private var wasMoving = false
    private var lastGreeting = 0.0

    var isPaused = false {
        didSet { petView.setPaused(isPaused) }
    }

    init() {
        petView = SpritePetView(frame: NSRect(origin: .zero, size: windowSize))
        window = NSWindow(
            contentRect: NSRect(origin: .zero, size: windowSize),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        window.contentView = petView
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        window.isReleasedWhenClosed = false
    }

    func start() {
        let mouse = NSEvent.mouseLocation
        let screen = screenContaining(mouse) ?? NSScreen.main
        let frame = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1200, height: 800)
        position = CGPoint(x: frame.midX, y: frame.midY)
        placeWindow()
        window.orderFrontRegardless()

        let timer = Timer(timeInterval: 1.0 / 60.0, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func callToCursor() {
        isPaused = false
        let mouse = NSEvent.mouseLocation
        position = CGPoint(x: mouse.x - 180, y: mouse.y - 38)
        petView.play(.jumping, for: 0.75)
        window.orderFrontRegardless()
    }

    func giveAffection() {
        petView.play(.waving, for: 1.8, hearts: true)
    }

    @objc private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let delta = min(max(now - lastTick, 0), 1.0 / 20.0)
        lastTick = now

        let mouse = NSEvent.mouseLocation
        let dx = mouse.x - position.x
        let dy = mouse.y - position.y
        let distance = hypot(dx, dy)
        let stopDistance: CGFloat = 58
        var speed: CGFloat = 0

        if !isPaused && distance > stopDistance {
            speed = min(560, max(105, (distance - stopDistance) * 3.5))
            let step = min(distance - stopDistance, speed * delta)
            position.x += dx / distance * step
            position.y += dy / distance * step
        }

        constrainToVisibleScreen(near: mouse)
        placeWindow()

        let moving = speed > 1
        petView.update(
            elapsed: delta,
            direction: dx < 0 ? .left : .right,
            speed: speed,
            moving: moving
        )

        if wasMoving && !moving && now - lastGreeting > 7 {
            lastGreeting = now
            petView.play(.waving, for: 1.25, hearts: true)
        }
        wasMoving = moving
    }

    private func placeWindow() {
        window.setFrameOrigin(NSPoint(
            x: position.x - windowSize.width / 2,
            y: position.y - windowSize.height / 2
        ))
    }

    private func constrainToVisibleScreen(near point: CGPoint) {
        guard let frame = (screenContaining(point) ?? NSScreen.main)?.visibleFrame else { return }
        let halfWidth = windowSize.width / 2
        let halfHeight = windowSize.height / 2
        position.x = min(max(position.x, frame.minX + halfWidth), frame.maxX - halfWidth)
        position.y = min(max(position.y, frame.minY + halfHeight), frame.maxY - halfHeight)
    }

    private func screenContaining(_ point: CGPoint) -> NSScreen? {
        NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) }
    }
}

enum LookDirection {
    case left
    case right
}

enum PetAnimation {
    case idle
    case runningRight
    case runningLeft
    case waving
    case jumping
    case waiting

    var row: Int {
        switch self {
        case .idle: 0
        case .runningRight: 1
        case .runningLeft: 2
        case .waving: 3
        case .jumping: 4
        case .waiting: 6
        }
    }

    var frameCount: Int {
        switch self {
        case .idle, .waiting: 6
        case .runningRight, .runningLeft: 8
        case .waving: 4
        case .jumping: 5
        }
    }

    var framesPerSecond: Double {
        switch self {
        case .idle: 3.2
        case .runningRight, .runningLeft: 11.5
        case .waving: 5.5
        case .jumping: 7
        case .waiting: 3.5
        }
    }
}

@MainActor
final class SpritePetView: NSView {
    private let cellSize = CGSize(width: 192, height: 208)
    private var atlas: CGImage?
    private var cachedFrames: [String: NSImage] = [:]
    private var animation: PetAnimation = .idle
    private var animationTime = 0.0
    private var temporaryAnimation: PetAnimation?
    private var temporaryUntil = 0.0
    private var heartsUntil = 0.0
    private var isPaused = false

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        loadAtlas()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        loadAtlas()
    }

    func update(elapsed: TimeInterval, direction: LookDirection, speed: CGFloat, moving: Bool) {
        let now = ProcessInfo.processInfo.systemUptime
        let next: PetAnimation

        if let temporaryAnimation, now < temporaryUntil {
            next = temporaryAnimation
        } else {
            temporaryAnimation = nil
            if isPaused {
                next = .waiting
            } else if moving {
                next = direction == .left ? .runningLeft : .runningRight
            } else {
                next = .idle
            }
        }

        if next.row != animation.row {
            animation = next
            animationTime = 0
        } else {
            animationTime += elapsed
        }
        needsDisplay = true
    }

    func setPaused(_ paused: Bool) {
        isPaused = paused
        animationTime = 0
        needsDisplay = true
    }

    func play(_ animation: PetAnimation, for duration: TimeInterval, hearts: Bool = false) {
        temporaryAnimation = animation
        temporaryUntil = ProcessInfo.processInfo.systemUptime + duration
        animationTime = 0
        if hearts { heartsUntil = ProcessInfo.processInfo.systemUptime + 1.05 }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let frameIndex = Int(animationTime * animation.framesPerSecond) % animation.frameCount

        if let frame = image(row: animation.row, column: frameIndex) {
            frame.draw(
                in: NSRect(x: 13, y: 10, width: 80, height: 87),
                from: .zero,
                operation: .sourceOver,
                fraction: 1,
                respectFlipped: true,
                hints: [.interpolation: NSImageInterpolation.high]
            )
        }
        drawHearts()
    }

    private func loadAtlas() {
        guard let path = Bundle.main.path(forResource: "CapivaraMobius", ofType: "png"),
              let image = NSImage(contentsOfFile: path),
              let source = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return
        }
        atlas = source
    }

    private func image(row: Int, column: Int) -> NSImage? {
        let key = "\(row)-\(column)"
        if let cached = cachedFrames[key] { return cached }
        guard let atlas else { return nil }

        let rect = CGRect(
            x: CGFloat(column) * cellSize.width,
            y: CGFloat(row) * cellSize.height,
            width: cellSize.width,
            height: cellSize.height
        )
        guard let crop = atlas.cropping(to: rect) else { return nil }
        let frame = NSImage(cgImage: crop, size: NSSize(width: cellSize.width, height: cellSize.height))
        cachedFrames[key] = frame
        return frame
    }

    private func drawHearts() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now < heartsUntil else { return }
        let progress = CGFloat(1.05 - (heartsUntil - now)) / 1.05
        let color = NSColor(red: 0.91, green: 0.34, blue: 0.39, alpha: max(0, 1 - progress))
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .bold),
            .foregroundColor: color,
        ]

        for (index, offset) in [-16.0, 1.0, 17.0].enumerated() {
            let rise = progress * CGFloat(22 + index * 5)
            NSAttributedString(string: "♥", attributes: attributes).draw(
                at: NSPoint(x: bounds.midX + offset - 5, y: 17 - rise)
            )
        }
    }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.run()

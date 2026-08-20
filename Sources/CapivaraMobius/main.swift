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
    private let windowSize = NSSize(width: 270, height: 210)
    private let petView: PetView
    private let window: NSWindow
    private var timer: Timer?
    private var position = CGPoint.zero
    private var lastTick = ProcessInfo.processInfo.systemUptime
    private var wasMoving = false
    private var lastGreeting = 0.0
    var isPaused = false {
        didSet {
            petView.showMessage(isPaused ? "pausa para pensar…" : "vamos! ∞", hearts: false)
        }
    }

    init() {
        petView = PetView(frame: NSRect(origin: .zero, size: windowSize))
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
        petView.showMessage("oi, humano.", hearts: false)

        let timer = Timer(timeInterval: 1.0 / 60.0, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func callToCursor() {
        isPaused = false
        let mouse = NSEvent.mouseLocation
        position = CGPoint(x: mouse.x - 310, y: mouse.y - 80)
        petView.showMessage("já vou!", hearts: false)
        window.orderFrontRegardless()
    }

    func giveAffection() {
        let messages = ["q.e.d. ♥", "carinho²", "hipótese confirmada!", "teorema do cafuné"]
        petView.showMessage(messages.randomElement() ?? "∞ vezes obrigada!", hearts: true)
    }

    @objc private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let delta = min(max(now - lastTick, 0), 1.0 / 20.0)
        lastTick = now

        let mouse = NSEvent.mouseLocation
        let dx = mouse.x - position.x
        let dy = mouse.y - position.y
        let distance = hypot(dx, dy)
        let stopDistance: CGFloat = 105
        var speed: CGFloat = 0

        if !isPaused && distance > stopDistance {
            speed = min(720, max(135, (distance - stopDistance) * 3.1))
            let step = min(distance - stopDistance, speed * delta)
            position.x += dx / distance * step
            position.y += dy / distance * step
        }

        constrainToVisibleScreen(near: mouse)
        placeWindow()

        let moving = speed > 1
        petView.update(
            elapsed: delta,
            horizontalDirection: dx < 0 ? -1 : 1,
            speed: speed,
            moving: moving
        )

        if wasMoving && !moving && now - lastGreeting > 6 {
            lastGreeting = now
            petView.showMessage("q.e.d. ♥", hearts: true)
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

@MainActor
final class PetView: NSView {
    private var animationTime = 0.0
    private var direction: CGFloat = 1
    private var speed: CGFloat = 0
    private var moving = false
    private var message = ""
    private var messageUntil = 0.0
    private var heartsUntil = 0.0

    override var isFlipped: Bool { true }

    func update(elapsed: TimeInterval, horizontalDirection: CGFloat, speed: CGFloat, moving: Bool) {
        animationTime += elapsed
        if abs(horizontalDirection) > 0.1 { direction = horizontalDirection }
        self.speed = speed
        self.moving = moving
        needsDisplay = true
    }

    func showMessage(_ text: String, hearts: Bool) {
        message = text
        messageUntil = ProcessInfo.processInfo.systemUptime + 2.6
        if hearts { heartsUntil = ProcessInfo.processInfo.systemUptime + 1.2 }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let context = NSGraphicsContext.current?.cgContext else { return }

        let phase = animationTime * (moving ? (speed > 420 ? 14 : 9) : 2)
        let bounce = moving ? sin(phase) * (speed > 420 ? 6 : 4) : sin(phase) * 1.2

        context.saveGState()
        context.translateBy(x: bounds.midX, y: 16 + bounce)
        context.scaleBy(x: direction, y: 1)
        context.translateBy(x: -bounds.midX, y: 0)
        drawCapybara(phase: phase)
        context.restoreGState()

        drawMessage()
        drawHearts()
    }

    private func drawCapybara(phase: Double) {
        let dark = NSColor(red: 0.25, green: 0.15, blue: 0.11, alpha: 1)
        let brown = NSColor(red: 0.58, green: 0.34, blue: 0.22, alpha: 1)
        let lightBrown = NSColor(red: 0.72, green: 0.45, blue: 0.30, alpha: 1)
        let lime = NSColor(red: 0.80, green: 1.00, blue: 0.30, alpha: 1)

        NSColor.black.withAlphaComponent(0.16).setFill()
        NSBezierPath(ovalIn: NSRect(x: 34, y: 162, width: 205, height: 27)).fill()

        let legSwing = moving ? CGFloat(sin(phase)) * 8 : 0
        drawLeg(x: 54, y: 133, angle: legSwing, dark: dark)
        drawLeg(x: 100, y: 136, angle: -legSwing, dark: dark)
        drawLeg(x: 151, y: 136, angle: legSwing, dark: dark)
        drawLeg(x: 197, y: 132, angle: -legSwing, dark: dark)

        fillStroke(NSBezierPath(roundedRect: NSRect(x: 28, y: 73, width: 185, height: 94), xRadius: 43, yRadius: 43), fill: brown, stroke: dark, width: 3)

        drawEar(NSRect(x: 151, y: 45, width: 32, height: 35), angle: -13, brown: brown, dark: dark)
        drawEar(NSRect(x: 211, y: 42, width: 31, height: 35), angle: 15, brown: brown, dark: dark)

        fillStroke(NSBezierPath(roundedRect: NSRect(x: 143, y: 57, width: 112, height: 105), xRadius: 48, yRadius: 48), fill: brown, stroke: dark, width: 3)
        fillStroke(NSBezierPath(roundedRect: NSRect(x: 192, y: 105, width: 67, height: 49), xRadius: 23, yRadius: 23), fill: lightBrown, stroke: dark, width: 3)

        dark.setFill()
        NSBezierPath(ovalIn: NSRect(x: 229, y: 115, width: 21, height: 15)).fill()

        let blink = fmod(animationTime, 4.3) > 4.12
        dark.setStroke()
        dark.setFill()
        if blink {
            let leftEye = NSBezierPath(); leftEye.move(to: NSPoint(x: 166, y: 100)); leftEye.line(to: NSPoint(x: 174, y: 100)); leftEye.lineWidth = 2; leftEye.stroke()
            let rightEye = NSBezierPath(); rightEye.move(to: NSPoint(x: 205, y: 99)); rightEye.line(to: NSPoint(x: 213, y: 99)); rightEye.lineWidth = 2; rightEye.stroke()
        } else {
            NSBezierPath(ovalIn: NSRect(x: 168, y: 95, width: 7, height: 10)).fill()
            NSBezierPath(ovalIn: NSRect(x: 207, y: 94, width: 7, height: 10)).fill()
        }

        let smile = NSBezierPath()
        smile.move(to: NSPoint(x: 225, y: 141))
        smile.curve(to: NSPoint(x: 245, y: 138), controlPoint1: NSPoint(x: 232, y: 147), controlPoint2: NSPoint(x: 240, y: 145))
        smile.lineWidth = 2
        smile.stroke()

        drawMobiusGlasses(dark: dark, lime: lime)

        dark.withAlphaComponent(0.35).setStroke()
        let furOne = NSBezierPath(); furOne.move(to: NSPoint(x: 70, y: 105)); furOne.curve(to: NSPoint(x: 96, y: 102), controlPoint1: NSPoint(x: 80, y: 99), controlPoint2: NSPoint(x: 88, y: 99)); furOne.lineWidth = 2; furOne.stroke()
        let furTwo = NSBezierPath(); furTwo.move(to: NSPoint(x: 91, y: 132)); furTwo.curve(to: NSPoint(x: 117, y: 135), controlPoint1: NSPoint(x: 100, y: 137), controlPoint2: NSPoint(x: 108, y: 138)); furTwo.lineWidth = 2; furTwo.stroke()
    }

    private func drawLeg(x: CGFloat, y: CGFloat, angle: CGFloat, dark: NSColor) {
        NSGraphicsContext.saveGraphicsState()
        let transform = NSAffineTransform()
        transform.translateX(by: x + 15, yBy: y)
        transform.rotate(byDegrees: angle)
        transform.translateX(by: -(x + 15), yBy: -y)
        transform.concat()
        dark.setFill()
        NSBezierPath(roundedRect: NSRect(x: x, y: y, width: 31, height: 43), xRadius: 12, yRadius: 12).fill()
        NSBezierPath(roundedRect: NSRect(x: x + 2, y: y + 33, width: 36, height: 13), xRadius: 7, yRadius: 7).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    private func drawEar(_ rect: NSRect, angle: CGFloat, brown: NSColor, dark: NSColor) {
        NSGraphicsContext.saveGraphicsState()
        let transform = NSAffineTransform()
        transform.translateX(by: rect.midX, yBy: rect.midY)
        transform.rotate(byDegrees: angle)
        transform.translateX(by: -rect.midX, yBy: -rect.midY)
        transform.concat()
        fillStroke(NSBezierPath(ovalIn: rect), fill: brown, stroke: dark, width: 3)
        dark.withAlphaComponent(0.52).setFill()
        NSBezierPath(ovalIn: rect.insetBy(dx: 8, dy: 8)).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    private func drawMobiusGlasses(dark: NSColor, lime: NSColor) {
        let path = NSBezierPath()
        path.move(to: NSPoint(x: 154, y: 90))
        path.curve(to: NSPoint(x: 188, y: 90), controlPoint1: NSPoint(x: 160, y: 70), controlPoint2: NSPoint(x: 181, y: 70))
        path.curve(to: NSPoint(x: 222, y: 90), controlPoint1: NSPoint(x: 196, y: 110), controlPoint2: NSPoint(x: 216, y: 110))
        path.curve(to: NSPoint(x: 188, y: 90), controlPoint1: NSPoint(x: 216, y: 70), controlPoint2: NSPoint(x: 196, y: 70))
        path.curve(to: NSPoint(x: 154, y: 90), controlPoint1: NSPoint(x: 181, y: 110), controlPoint2: NSPoint(x: 160, y: 110))
        path.lineCapStyle = .round
        dark.setStroke(); path.lineWidth = 8; path.stroke()
        lime.setStroke(); path.lineWidth = 4; path.stroke()

        dark.setStroke()
        let twist = NSBezierPath(); twist.move(to: NSPoint(x: 184, y: 83)); twist.line(to: NSPoint(x: 193, y: 97)); twist.lineWidth = 2; twist.stroke()
    }

    private func drawMessage() {
        guard ProcessInfo.processInfo.systemUptime < messageUntil else { return }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: NSColor(red: 0.15, green: 0.20, blue: 0.16, alpha: 1),
        ]
        let text = NSAttributedString(string: message, attributes: attributes)
        let textSize = text.size()
        let bubble = NSRect(x: bounds.midX - textSize.width / 2 - 11, y: 2, width: textSize.width + 22, height: 29)
        fillStroke(
            NSBezierPath(roundedRect: bubble, xRadius: 12, yRadius: 12),
            fill: NSColor(red: 1, green: 0.98, blue: 0.90, alpha: 0.96),
            stroke: NSColor(red: 0.15, green: 0.20, blue: 0.16, alpha: 1),
            width: 2
        )
        text.draw(at: NSPoint(x: bubble.minX + 11, y: bubble.minY + 7))
    }

    private func drawHearts() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now < heartsUntil else { return }
        let progress = CGFloat(1.2 - (heartsUntil - now)) / 1.2
        let color = NSColor(red: 0.86, green: 0.28, blue: 0.34, alpha: max(0, 1 - progress))
        let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 18), .foregroundColor: color]
        for (index, offset) in [-34.0, 0.0, 34.0].enumerated() {
            let rise = progress * CGFloat(44 + index * 9)
            NSAttributedString(string: "♥", attributes: attributes).draw(at: NSPoint(x: bounds.midX + offset - 7, y: 56 - rise))
        }
    }

    private func fillStroke(_ path: NSBezierPath, fill: NSColor, stroke: NSColor, width: CGFloat) {
        fill.setFill(); path.fill()
        stroke.setStroke(); path.lineWidth = width; path.stroke()
    }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.run()

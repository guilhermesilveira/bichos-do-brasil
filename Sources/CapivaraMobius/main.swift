import AppKit
import ImageIO
import ServiceManagement
import UniformTypeIdentifiers

enum PetApplicationIdentity {
    static let currentBundleIdentifier = "br.com.guilhermesilveira.bichos-do-brasil"
    static let legacyBundleIdentifiers = ["br.com.guilhermesilveira.capivara-mobius"]

    static func isCompetingPetApplication(
        bundleIdentifier: String?,
        processIdentifier: pid_t,
        currentProcessIdentifier: pid_t
    ) -> Bool {
        guard processIdentifier != currentProcessIdentifier,
              let bundleIdentifier else {
            return false
        }

        return bundleIdentifier == currentBundleIdentifier ||
            legacyBundleIdentifiers.contains(bundleIdentifier)
    }
}

enum PetImportError: LocalizedError {
    case invalidFile
    case fileTooLarge
    case applicationSupportUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidFile:
            return "Este arquivo não é um bichinho válido."
        case .fileTooLarge:
            return "O arquivo do bichinho ultrapassa o limite de 64 MB."
        case .applicationSupportUnavailable:
            return "Não foi possível acessar a pasta de dados do aplicativo."
        }
    }
}

enum PetActivationError: LocalizedError {
    case invalidLink
    case missingPackageURL
    case insecurePackageURL
    case unexpectedPackageHost
    case invalidPackagePath
    case invalidServerResponse
    case redirectedDownload
    case expiredActivation
    case serverRejectedDownload
    case downloadFailed

    var errorDescription: String? {
        switch self {
        case .invalidLink:
            return "Este link de ativação não é válido."
        case .missingPackageURL:
            return "O link de ativação não informa qual bichinho deve ser baixado."
        case .insecurePackageURL:
            return "Por segurança, o bichinho só pode ser baixado por uma conexão HTTPS."
        case .unexpectedPackageHost:
            return "Este link não pertence ao site oficial dos Bichos do Brasil."
        case .invalidPackagePath:
            return "Este link não aponta para um bichinho disponível para ativação."
        case .invalidServerResponse:
            return "O site retornou uma resposta inesperada ao baixar o bichinho."
        case .redirectedDownload:
            return "O site tentou redirecionar o download. Abra sua coleção e tente ativar o bichinho novamente."
        case .expiredActivation:
            return "Este link expirou ou já foi usado. Abra Minha coleção e tente ativar o bichinho novamente."
        case .serverRejectedDownload:
            return "O site não autorizou o download deste bichinho. Entre novamente na sua coleção e tente outra vez."
        case .downloadFailed:
            return "Não foi possível baixar o bichinho. Verifique sua conexão e tente novamente."
        }
    }
}

struct PetActivationRequest {
    static let scheme = "bichosdobrasil"
    static let command = "ativar"
    static let allowedPackageHosts = Set([
        "bichosdobrasil.matesia.com.br",
        "bichos-do-brasil.guilherme-silveira.chatgpt.site",
    ])
    static let allowedPackagePathPrefix = "/api/activate/"

    let packageURL: URL

    init(url: URL) throws {
        guard url.scheme?.lowercased() == Self.scheme,
              url.host?.lowercased() == Self.command,
              url.user == nil,
              url.password == nil,
              url.port == nil,
              url.path.isEmpty,
              url.fragment == nil,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let queryItems = components.queryItems,
              queryItems.count == 1,
              queryItems[0].name == "url" else {
            throw PetActivationError.invalidLink
        }

        guard let packageValue = queryItems[0].value,
              !packageValue.isEmpty,
              let packageURL = URL(string: packageValue) else {
            throw PetActivationError.missingPackageURL
        }

        try Self.validate(packageURL: packageURL)
        self.packageURL = packageURL
    }

    static func validate(packageURL: URL) throws {
        guard let components = URLComponents(url: packageURL, resolvingAgainstBaseURL: false) else {
            throw PetActivationError.invalidPackagePath
        }
        guard packageURL.scheme?.lowercased() == "https" else {
            throw PetActivationError.insecurePackageURL
        }
        guard packageURL.host.map({ allowedPackageHosts.contains($0.lowercased()) }) == true,
              packageURL.user == nil,
              packageURL.password == nil,
              packageURL.port == nil,
              packageURL.query == nil,
              packageURL.fragment == nil else {
            throw PetActivationError.unexpectedPackageHost
        }
        let token = String(packageURL.path.dropFirst(allowedPackagePathPrefix.count))
        guard packageURL.path.hasPrefix(allowedPackagePathPrefix),
              packageURL.path == allowedPackagePathPrefix + token,
              components.percentEncodedPath == allowedPackagePathPrefix + token,
              isBase64URLToken(token) else {
            throw PetActivationError.invalidPackagePath
        }
    }

    private static func isBase64URLToken(_ token: String) -> Bool {
        token.utf8.count == 43 && token.utf8.allSatisfy { byte in
            (65...90).contains(byte) ||
                (97...122).contains(byte) ||
                (48...57).contains(byte) ||
                byte == 45 ||
                byte == 95
        }
    }
}

struct PetAtlasStore {
    static let atlasSize = CGSize(width: 1536, height: 2288)
    static let packageExtension = "bichinho"
    static let maximumPackageSize = 64 * 1024 * 1024
    private static let readChunkSize = 1024 * 1024

    private let fileManager: FileManager
    private let bundle: Bundle

    init(fileManager: FileManager = .default, bundle: Bundle = .main) {
        self.fileManager = fileManager
        self.bundle = bundle
    }

    func initialAtlas() -> CGImage? {
        if let activeURL = try? activePetURL(),
           let activeAtlas = try? Self.loadAtlas(at: activeURL) {
            return activeAtlas
        }

        guard let bundledURL = bundle.url(forResource: "Pet", withExtension: "png") else {
            return nil
        }
        return try? Self.loadAtlas(at: bundledURL)
    }

    func install(from sourceURL: URL) throws -> CGImage {
        guard sourceURL.pathExtension.lowercased() == Self.packageExtension else {
            throw PetImportError.invalidFile
        }

        return try install(data: Self.readData(at: sourceURL))
    }

    func install(data: Data) throws -> CGImage {
        guard data.count <= Self.maximumPackageSize else {
            throw PetImportError.fileTooLarge
        }
        guard let atlas = Self.loadAtlas(from: data) else {
            throw PetImportError.invalidFile
        }

        let destinationURL = try activePetURL(createDirectory: true)
        try data.write(to: destinationURL, options: .atomic)
        return atlas
    }

    private func activePetURL(createDirectory: Bool = false) throws -> URL {
        guard let applicationSupport = fileManager.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            throw PetImportError.applicationSupportUnavailable
        }

        let directory = applicationSupport.appendingPathComponent("Bichos do Brasil", isDirectory: true)
        if createDirectory {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory.appendingPathComponent("ActivePet.bichinho", isDirectory: false)
    }

    private static func loadAtlas(at url: URL) throws -> CGImage? {
        loadAtlas(from: try readData(at: url))
    }

    private static func readData(at url: URL) throws -> Data {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }

        var data = Data()
        data.reserveCapacity(min(maximumPackageSize, readChunkSize))

        while data.count <= maximumPackageSize {
            let bytesRemaining = maximumPackageSize + 1 - data.count
            let requestedCount = min(readChunkSize, bytesRemaining)
            guard let chunk = try handle.read(upToCount: requestedCount), !chunk.isEmpty else {
                return data
            }
            data.append(chunk)
        }

        throw PetImportError.fileTooLarge
    }

    private static func loadAtlas(from data: Data) -> CGImage? {
        guard !data.isEmpty,
              data.count <= maximumPackageSize,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) as String? == UTType.png.identifier,
              CGImageSourceGetCount(source) == 1,
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.width == Int(atlasSize.width),
              image.height == Int(atlasSize.height),
              imageHasAlpha(image) else {
            return nil
        }
        return image
    }

    private static func imageHasAlpha(_ image: CGImage) -> Bool {
        switch image.alphaInfo {
        case .none, .noneSkipFirst, .noneSkipLast:
            return false
        case .premultipliedLast, .premultipliedFirst, .last, .first, .alphaOnly:
            return true
        @unknown default:
            return false
        }
    }
}

final class RemotePetDownloader: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    typealias Completion = @MainActor (Result<Data, Error>) -> Void

    private let packageURL: URL
    private let completion: Completion
    private let configuration: URLSessionConfiguration
    private let delegateQueue: OperationQueue
    private var session: URLSession?
    private var receivedData = Data()
    private var isFinished = false

    init(
        packageURL: URL,
        configuration: URLSessionConfiguration = .ephemeral,
        completion: @escaping Completion
    ) {
        self.packageURL = packageURL
        self.configuration = configuration
        self.completion = completion
        delegateQueue = OperationQueue()
        delegateQueue.maxConcurrentOperationCount = 1
        delegateQueue.name = "BichosDoBrasil.RemotePetDownloader"
        super.init()
    }

    func start() {
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: delegateQueue)
        self.session = session
        var request = URLRequest(url: packageURL)
        request.httpMethod = "POST"
        request.setValue("application/x-bichinho", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        session.dataTask(with: request).resume()
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
        finish(.failure(PetActivationError.redirectedDownload))
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        guard let responseURL = response.url,
              (try? PetActivationRequest.validate(packageURL: responseURL)) != nil,
              let httpResponse = response as? HTTPURLResponse else {
            completionHandler(.cancel)
            finish(.failure(PetActivationError.invalidServerResponse))
            return
        }
        guard httpResponse.statusCode != 410 else {
            completionHandler(.cancel)
            finish(.failure(PetActivationError.expiredActivation))
            return
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            completionHandler(.cancel)
            finish(.failure(PetActivationError.serverRejectedDownload))
            return
        }
        guard response.expectedContentLength <= Int64(PetAtlasStore.maximumPackageSize) ||
                response.expectedContentLength == NSURLSessionTransferSizeUnknown else {
            completionHandler(.cancel)
            finish(.failure(PetImportError.fileTooLarge))
            return
        }
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard !isFinished else { return }
        guard receivedData.count <= PetAtlasStore.maximumPackageSize - data.count else {
            dataTask.cancel()
            finish(.failure(PetImportError.fileTooLarge))
            return
        }
        receivedData.append(data)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard !isFinished else { return }
        if error != nil {
            finish(.failure(PetActivationError.downloadFailed))
        } else {
            finish(.success(receivedData))
        }
    }

    private func finish(_ result: Result<Data, Error>) {
        guard !isFinished else { return }
        isFinished = true
        session?.finishTasksAndInvalidate()
        session = nil
        Task { @MainActor in
            completion(result)
        }
    }
}

@MainActor
final class LaunchAtLoginManager {
    private let defaultsKey = "LaunchAtLoginRequested"
    private let service = SMAppService.mainApp

    var isRequested: Bool {
        UserDefaults.standard.bool(forKey: defaultsKey)
    }

    var statusText: String {
        switch service.status {
        case .enabled:
            return "Ativo: o bichinho vai aparecer quando você entrar no Mac."
        case .requiresApproval:
            return "Ative Bichos do Brasil em Ajustes do Sistema › Geral › Itens de Início."
        case .notRegistered:
            return isRequested
                ? "A inicialização automática ainda não foi registrada."
                : "O bichinho só abre quando você iniciar o aplicativo."
        case .notFound:
            return "O macOS não encontrou o aplicativo para iniciar automaticamente."
        @unknown default:
            return "Não foi possível consultar a inicialização automática."
        }
    }

    func enableByDefaultIfNeeded() {
        guard UserDefaults.standard.object(forKey: defaultsKey) == nil else { return }
        UserDefaults.standard.set(true, forKey: defaultsKey)
        try? registerIfNeeded()
    }

    func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try registerIfNeeded()
        } else if service.status != .notRegistered {
            try service.unregister()
        }
        UserDefaults.standard.set(enabled, forKey: defaultsKey)
    }

    private func registerIfNeeded() throws {
        guard service.status == .notRegistered || service.status == .notFound else { return }
        try service.register()
    }
}

@MainActor
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    private static let collectionURL = URL(
        string: "https://bichosdobrasil.matesia.com.br/minha-colecao"
    )!
    private let launchAtLogin: LaunchAtLoginManager
    private let launchCheckbox: NSButton
    private let statusLabel: NSTextField

    init(launchAtLogin: LaunchAtLoginManager) {
        self.launchAtLogin = launchAtLogin
        launchCheckbox = NSButton(
            checkboxWithTitle: "Iniciar automaticamente com o computador",
            target: nil,
            action: nil
        )
        statusLabel = NSTextField(wrappingLabelWithString: "")

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 470, height: 310),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Bichos do Brasil"
        window.isReleasedWhenClosed = false
        window.center()

        super.init(window: window)
        window.delegate = self
        buildContent(in: window)
    }

    required init?(coder: NSCoder) {
        nil
    }

    func show() {
        refresh()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func buildContent(in window: NSWindow) {
        let title = NSTextField(labelWithString: "Seu bichinho está passeando")
        title.font = .systemFont(ofSize: 22, weight: .bold)

        let explanation = NSTextField(
            wrappingLabelWithString: "Clique no bichinho sempre que quiser voltar a esta janela."
        )
        explanation.textColor = .secondaryLabelColor

        let collectionButton = NSButton(
            title: "Abrir Minha coleção…",
            target: self,
            action: #selector(openCollection)
        )
        collectionButton.bezelStyle = .rounded
        collectionButton.controlSize = .large

        let collectionExplanation = NSTextField(
            wrappingLabelWithString: "Abra boosters, veja seus personagens e baixe outro bichinho para ativar."
        )
        collectionExplanation.font = .systemFont(ofSize: 12)
        collectionExplanation.textColor = .secondaryLabelColor

        launchCheckbox.target = self
        launchCheckbox.action = #selector(toggleLaunchAtLogin)

        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.maximumNumberOfLines = 2

        let closeButton = NSButton(title: "Fechar janela", target: self, action: #selector(closeWindow))
        closeButton.keyEquivalent = "\r"
        let quitButton = NSButton(title: "Parar Bichos do Brasil", target: self, action: #selector(quitApplication))
        quitButton.bezelColor = .systemRed

        let buttonRow = NSStackView(views: [quitButton, NSView(), closeButton])
        buttonRow.orientation = .horizontal
        buttonRow.spacing = 12
        buttonRow.distribution = .fill

        let stack = NSStackView(views: [
            title,
            explanation,
            collectionButton,
            collectionExplanation,
            launchCheckbox,
            statusLabel,
            buttonRow,
        ])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 13
        stack.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(stack)
        window.contentView = content

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -28),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 26),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -24),
            buttonRow.widthAnchor.constraint(equalTo: stack.widthAnchor),
        ])
    }

    private func refresh() {
        launchCheckbox.state = launchAtLogin.isRequested ? .on : .off
        statusLabel.stringValue = launchAtLogin.statusText
    }

    @objc private func toggleLaunchAtLogin() {
        let requested = launchCheckbox.state == .on
        do {
            try launchAtLogin.setEnabled(requested)
        } catch {
            refresh()
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "Não foi possível alterar a inicialização automática"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
        refresh()
    }

    @objc private func closeWindow() {
        window?.performClose(nil)
    }

    @objc private func openCollection() {
        NSWorkspace.shared.open(Self.collectionURL)
    }

    @objc private func quitApplication() {
        NSApp.terminate(nil)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var petController: PetController?
    private let launchAtLogin = LaunchAtLoginManager()
    private var settingsWindowController: SettingsWindowController?
    private var statusItem: NSStatusItem?
    private var pauseItem: NSMenuItem?
    private var pendingPetURLs: [URL] = []
    private var remoteDownloads: [UUID: RemotePetDownloader] = [:]

    func applicationWillFinishLaunching(_ notification: Notification) {
        terminateCompetingPetApplications()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        launchAtLogin.enableByDefaultIfNeeded()

        let settings = SettingsWindowController(launchAtLogin: launchAtLogin)
        settingsWindowController = settings

        let controller = PetController { [weak self] in
            self?.settingsWindowController?.show()
        }
        petController = controller
        controller.start()
        installMenuBarItem()

        for url in pendingPetURLs {
            handleOpenURL(url)
        }
        pendingPetURLs.removeAll()
    }

    func applicationWillTerminate(_ notification: Notification) {
        petController?.stop()
    }

    private func terminateCompetingPetApplications() {
        let currentProcessIdentifier = ProcessInfo.processInfo.processIdentifier
        let bundleIdentifiers = [PetApplicationIdentity.currentBundleIdentifier] +
            PetApplicationIdentity.legacyBundleIdentifiers

        for bundleIdentifier in bundleIdentifiers {
            for application in NSRunningApplication.runningApplications(
                withBundleIdentifier: bundleIdentifier
            ) where PetApplicationIdentity.isCompetingPetApplication(
                bundleIdentifier: application.bundleIdentifier,
                processIdentifier: application.processIdentifier,
                currentProcessIdentifier: currentProcessIdentifier
            ) {
                application.terminate()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    if !application.isTerminated {
                        application.forceTerminate()
                    }
                }
            }
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard petController != nil else {
            pendingPetURLs.append(contentsOf: urls)
            return
        }

        for url in urls {
            handleOpenURL(url)
        }
    }

    private func installMenuBarItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "∞"
        item.button?.font = .systemFont(ofSize: 18, weight: .semibold)
        item.button?.toolTip = "Bichos do Brasil"

        let menu = NSMenu()
        menu.addItem(withTitle: "Chamar o bichinho", action: #selector(callPet), keyEquivalent: "c").target = self
        menu.addItem(withTitle: "Fazer carinho", action: #selector(pet), keyEquivalent: "k").target = self
        menu.addItem(withTitle: "Ajustes…", action: #selector(showSettings), keyEquivalent: ",").target = self

        let pause = menu.addItem(withTitle: "Pausar perseguição", action: #selector(togglePause), keyEquivalent: "p")
        pause.target = self
        pauseItem = pause

        menu.addItem(.separator())
        menu.addItem(withTitle: "Sair dos Bichos do Brasil", action: #selector(quit), keyEquivalent: "q").target = self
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

    @objc private func showSettings() {
        settingsWindowController?.show()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func handleOpenURL(_ url: URL) {
        if url.isFileURL {
            importPet(at: url)
        } else if url.scheme?.lowercased() == PetActivationRequest.scheme {
            activatePet(from: url)
        } else {
            showImportError(PetActivationError.invalidLink)
        }
    }

    private func importPet(at url: URL) {
        let hasSecurityAccess = url.startAccessingSecurityScopedResource()
        defer {
            if hasSecurityAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            try petController?.installPet(from: url)
        } catch {
            showImportError(error)
        }
    }

    private func activatePet(from activationURL: URL) {
        let request: PetActivationRequest
        do {
            request = try PetActivationRequest(url: activationURL)
        } catch {
            showImportError(error)
            return
        }

        let downloadID = UUID()
        let downloader = RemotePetDownloader(packageURL: request.packageURL) { [weak self] result in
            guard let self else { return }
            remoteDownloads.removeValue(forKey: downloadID)
            do {
                let data = try result.get()
                try petController?.installPet(data: data)
            } catch {
                showImportError(error)
            }
        }
        remoteDownloads[downloadID] = downloader
        downloader.start()
    }

    private func showImportError(_ error: Error) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Não foi possível ativar o bichinho"
        alert.informativeText = error.localizedDescription
        alert.runModal()
    }
}

@MainActor
final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class PetController {
    private let windowSize = NSSize(width: 53, height: 52)
    private let atlasStore = PetAtlasStore()
    private let petView: SpritePetView
    private let window: PetPanel
    private var timer: Timer?
    private var position = CGPoint.zero
    private var lastTick = ProcessInfo.processInfo.systemUptime
    private var wasMoving = false
    private var lastGreeting = 0.0
    var isPaused = false {
        didSet { petView.setPaused(isPaused) }
    }

    init(onPetClicked: @escaping () -> Void) {
        petView = SpritePetView(frame: NSRect(origin: .zero, size: windowSize))
        window = PetPanel(
            contentRect: NSRect(origin: .zero, size: windowSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        window.contentView = petView
        window.isFloatingPanel = true
        window.becomesKeyOnlyIfNeeded = true
        window.hidesOnDeactivate = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = false
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        window.isReleasedWhenClosed = false

        petView.onClick = onPetClicked
        petView.setAtlas(atlasStore.initialAtlas())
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

    func stop() {
        timer?.invalidate()
        timer = nil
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

    func installPet(from url: URL) throws {
        let atlas = try atlasStore.install(from: url)
        activate(atlas)
    }

    func installPet(data: Data) throws {
        let atlas = try atlasStore.install(data: data)
        activate(atlas)
    }

    private func activate(_ atlas: CGImage) {
        petView.setAtlas(atlas)
        petView.play(.jumping, for: 0.75, hearts: true)
        window.orderFrontRegardless()
    }

    @objc private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let delta = min(max(now - lastTick, 0), 1.0 / 20.0)
        lastTick = now

        let mouse = NSEvent.mouseLocation
        let dx = mouse.x - position.x
        let dy = mouse.y - position.y
        let distance = hypot(dx, dy)
        let stopDistance: CGFloat = 75.4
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
    var onClick: (() -> Void)?
    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func mouseDown(with event: NSEvent) {
        onClick?()
    }

    func setAtlas(_ atlas: CGImage?) {
        self.atlas = atlas
        cachedFrames.removeAll(keepingCapacity: true)
        animation = .idle
        animationTime = 0
        needsDisplay = true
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
                in: NSRect(x: 6.5, y: 5, width: 40, height: 43.5),
                from: .zero,
                operation: .sourceOver,
                fraction: 1,
                respectFlipped: true,
                hints: [.interpolation: NSImageInterpolation.high]
            )
        }
        drawHearts()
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

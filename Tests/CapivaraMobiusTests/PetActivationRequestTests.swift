import Foundation
import Testing
@testable import CapivaraMobius

struct PetApplicationIdentityTests {
    private let currentPID: pid_t = 100

    @Test func rejectsCurrentProcess() {
        #expect(!PetApplicationIdentity.isCompetingPetApplication(
            bundleIdentifier: PetApplicationIdentity.currentBundleIdentifier,
            processIdentifier: currentPID,
            currentProcessIdentifier: currentPID
        ))
    }

    @Test(arguments: [
        "br.com.guilhermesilveira.bichos-do-brasil",
        "br.com.guilhermesilveira.capivara-mobius",
    ])
    func recognizesOtherPetProcesses(_ bundleIdentifier: String) {
        #expect(PetApplicationIdentity.isCompetingPetApplication(
            bundleIdentifier: bundleIdentifier,
            processIdentifier: 101,
            currentProcessIdentifier: currentPID
        ))
    }

    @Test func ignoresUnrelatedApplications() {
        #expect(!PetApplicationIdentity.isCompetingPetApplication(
            bundleIdentifier: "com.apple.Finder",
            processIdentifier: 101,
            currentProcessIdentifier: currentPID
        ))
    }
}

struct PetActivationRequestTests {
    private let token = String(repeating: "A", count: 43)

    @Test(arguments: [
        "bichosdobrasil.matesia.com.br",
        "bichos-do-brasil.guilherme-silveira.chatgpt.site",
    ])
    func acceptsCanonicalActivationURI(host: String) throws {
        let packageURL = "https://\(host)/api/activate/\(token)"
        let encoded = packageURL.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
        let activationURL = URL(string: "bichosdobrasil://ativar?url=\(encoded)")!

        #expect(try PetActivationRequest(url: activationURL).packageURL.absoluteString == packageURL)
    }

    @Test(arguments: [
        "http://bichos-do-brasil.guilherme-silveira.chatgpt.site/api/activate/" + String(repeating: "A", count: 43),
        "https://example.com/api/activate/" + String(repeating: "A", count: 43),
        "https://bichos-do-brasil.guilherme-silveira.chatgpt.site/api/activate/short",
        "https://bichos-do-brasil.guilherme-silveira.chatgpt.site/api/activate/" + String(repeating: "A", count: 42) + "=",
        "https://bichos-do-brasil.guilherme-silveira.chatgpt.site/api/activate/%41" + String(repeating: "A", count: 42),
        "https://bichos-do-brasil.guilherme-silveira.chatgpt.site/api/activate/" + String(repeating: "A", count: 43) + "?extra=1",
        "https://bichos-do-brasil.guilherme-silveira.chatgpt.site/api/activate/" + String(repeating: "A", count: 43) + "#fragment",
    ])
    func rejectsNonCanonicalPackageURL(_ packageURL: String) {
        #expect(throws: (any Error).self) {
            try PetActivationRequest.validate(packageURL: URL(string: packageURL)!)
        }
    }

    @Test(arguments: [
        "bichosdobrasil://outro?url=https%3A%2F%2Fbichos-do-brasil.guilherme-silveira.chatgpt.site%2Fapi%2Factivate%2FAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
        "bichosdobrasil://ativar/?url=https%3A%2F%2Fbichos-do-brasil.guilherme-silveira.chatgpt.site%2Fapi%2Factivate%2FAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
        "bichosdobrasil://ativar?url=https%3A%2F%2Fbichos-do-brasil.guilherme-silveira.chatgpt.site%2Fapi%2Factivate%2FAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA&extra=1",
        "bichosdobrasil://ativar?url=https%3A%2F%2Fbichos-do-brasil.guilherme-silveira.chatgpt.site%2Fapi%2Factivate%2FAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA#fragment",
    ])
    func rejectsNonCanonicalActivationURI(_ value: String) {
        #expect(throws: (any Error).self) {
            try PetActivationRequest(url: URL(string: value)!)
        }
    }
}

@Suite(.serialized)
struct RemotePetDownloaderTests {
    private let packageURL = URL(
        string: "https://bichos-do-brasil.guilherme-silveira.chatgpt.site/api/activate/" +
            String(repeating: "A", count: 43)
    )!

    @Test @MainActor func redeemsPackageWithPost() async throws {
        StubURLProtocol.handler = { request, stub in
            #expect(request.httpMethod == "POST")
            #expect(request.value(forHTTPHeaderField: "Accept") == "application/x-bichinho")
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: "HTTP/1.1",
                headerFields: ["Content-Length": "3"]
            )!
            stub.client?.urlProtocol(stub, didReceive: response, cacheStoragePolicy: .notAllowed)
            stub.client?.urlProtocol(stub, didLoad: Data("png".utf8))
            stub.client?.urlProtocolDidFinishLoading(stub)
        }

        let result = await download()
        #expect(try result.get() == Data("png".utf8))
    }

    @Test @MainActor func rejectsOversizedResponseBeforeReadingIt() async {
        StubURLProtocol.handler = { request, stub in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: "HTTP/1.1",
                headerFields: ["Content-Length": "\(PetAtlasStore.maximumPackageSize + 1)"]
            )!
            stub.client?.urlProtocol(stub, didReceive: response, cacheStoragePolicy: .notAllowed)
            stub.client?.urlProtocolDidFinishLoading(stub)
        }

        let result = await download()
        #expect(throws: (any Error).self) {
            try result.get()
        }
        if case .failure(let error) = result {
            #expect(error.localizedDescription == PetImportError.fileTooLarge.localizedDescription)
        }
    }

    @Test @MainActor func rejectsEveryRedirect() async {
        StubURLProtocol.handler = { request, stub in
            let redirectedURL = URL(
                string: "https://bichos-do-brasil.guilherme-silveira.chatgpt.site/api/activate/" +
                    String(repeating: "B", count: 43)
            )!
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 302,
                httpVersion: "HTTP/1.1",
                headerFields: ["Location": redirectedURL.absoluteString]
            )!
            stub.client?.urlProtocol(
                stub,
                wasRedirectedTo: URLRequest(url: redirectedURL),
                redirectResponse: response
            )
        }

        let result = await download()
        #expect(throws: (any Error).self) {
            try result.get()
        }
        if case .failure(let error) = result {
            #expect(error.localizedDescription == PetActivationError.redirectedDownload.localizedDescription)
        }
    }

    @Test @MainActor func explainsExpiredOrReplayedActivation() async {
        StubURLProtocol.handler = { request, stub in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 410,
                httpVersion: "HTTP/1.1",
                headerFields: nil
            )!
            stub.client?.urlProtocol(stub, didReceive: response, cacheStoragePolicy: .notAllowed)
            stub.client?.urlProtocolDidFinishLoading(stub)
        }

        let result = await download()
        if case .failure(let error) = result {
            #expect(error.localizedDescription == PetActivationError.expiredActivation.localizedDescription)
        } else {
            Issue.record("Um passe expirado não pode concluir o download")
        }
    }

    @MainActor private func download() async -> Result<Data, Error> {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return await withCheckedContinuation { continuation in
            RemotePetDownloader(packageURL: packageURL, configuration: configuration) { result in
                continuation.resume(returning: result)
            }.start()
        }
    }
}

final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var handler: ((URLRequest, StubURLProtocol) -> Void)?

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            Issue.record("StubURLProtocol não recebeu um handler")
            return
        }
        handler(request, self)
    }

    override func stopLoading() {}
}

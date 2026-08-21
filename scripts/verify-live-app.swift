import AppKit
import CoreGraphics
import Darwin
import Foundation
import ImageIO

func fail(_ message: String, code: Int32) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(code)
}

guard let expectedPID = ProcessInfo.processInfo.environment["BICHOS_VERIFY_PID"].flatMap(Int32.init),
      let app = NSWorkspace.shared.runningApplications.first(where: { $0.processIdentifier == expectedPID }),
      let bundleURL = app.bundleURL,
      let bundle = Bundle(url: bundleURL) else {
    fail("aplicativo em execução não encontrado", code: 2)
}

guard bundle.bundleIdentifier == "br.com.guilhermesilveira.bichos-do-brasil" else {
    fail("bundle id inesperado", code: 3)
}

guard bundle.object(forInfoDictionaryKey: "PetID") as? String == "mobivara" else {
    fail("a Mobivara não é o bichinho principal embutido", code: 4)
}

let resourceURL = bundleURL.appendingPathComponent("Contents/Resources")
let resources = (try? FileManager.default.contentsOfDirectory(atPath: resourceURL.path)) ?? []
guard resources.filter({ $0.hasSuffix(".png") }) == ["Pet.png"] else {
    fail("o aplicativo deve conter somente Pet.png", code: 5)
}

let petURL = resourceURL.appendingPathComponent("Pet.png")
guard let imageSource = CGImageSourceCreateWithURL(petURL as CFURL, nil),
      let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [CFString: Any],
      properties[kCGImagePropertyPixelWidth] as? Int == 1536,
      properties[kCGImagePropertyPixelHeight] as? Int == 2288 else {
    fail("Pet.png deve ser um atlas 1536x2288", code: 6)
}

func petWindowExists() -> Bool {
    let windows = CGWindowListCopyWindowInfo(
        [.optionOnScreenOnly, .excludeDesktopElements],
        kCGNullWindowID
    ) as? [[String: Any]] ?? []

    for item in windows {
        guard (item[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == expectedPID,
              (item[kCGWindowIsOnscreen as String] as? NSNumber)?.boolValue == true,
              let raw = item[kCGWindowBounds as String] as? [String: Any],
              let width = (raw["Width"] as? NSNumber)?.doubleValue,
              let height = (raw["Height"] as? NSNumber)?.doubleValue else { continue }
        if abs(width - 53) <= 0.5 && abs(height - 52) <= 0.5 {
            return true
        }
    }
    return false
}

for _ in 0..<40 {
    if petWindowExists() {
        print("PASS: app único, Mobivara embutida e uma janela de bichinho")
        exit(0)
    }
    usleep(100_000)
}

fail("a janela do bichinho não apareceu", code: 7)

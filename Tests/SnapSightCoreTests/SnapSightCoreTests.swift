import XCTest
import AppKit
import CoreGraphics
@testable import SnapSightCore

final class SnapSightCoreTests: XCTestCase {
    func testSettingsStoreRoundTrip() {
        let suite = "snapsight.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = SettingsStore(defaults: defaults)
        var settings = store.load()
        settings.language = .turkish
        settings.autoCopyOnSave = false
        settings.playSounds = false
        settings.saveDirectory = "/tmp/snapsight-test"
        store.save(settings)

        let reloaded = store.load()
        XCTAssertEqual(reloaded, settings)
    }

    func testImageAnnotatorRendersShapesOntoCGImage() {
        let base = makeSolidImage(width: 240, height: 160, r: 240, g: 240, b: 240)
        let shapes = [
            AnnotationShape(tool: .rectangle, start: CGPoint(x: 0.1, y: 0.1), end: CGPoint(x: 0.5, y: 0.5), color: .red),
            AnnotationShape(tool: .arrow, start: CGPoint(x: 0.2, y: 0.8), end: CGPoint(x: 0.8, y: 0.2), color: .blue),
            AnnotationShape(tool: .blur, start: CGPoint(x: 0.55, y: 0.55), end: CGPoint(x: 0.9, y: 0.9)),
            AnnotationShape(tool: .highlight, start: CGPoint(x: 0.1, y: 0.7), end: CGPoint(x: 0.4, y: 0.9), color: .yellow)
        ]

        let rendered = ImageAnnotator.render(base: base, shapes: shapes)
        XCTAssertEqual(rendered.width, base.width)
        XCTAssertEqual(rendered.height, base.height)
        XCTAssertNotEqual(pixelSum(base), pixelSum(rendered))
    }

    func testOCREngineReadsRenderedText() throws {
        let textImage = makeTextImage(text: "SNAPSIGHT OCR 2026", width: 520, height: 140)
        let recognized = try OCREngine.recognizeText(in: textImage, languages: ["en-US", "tr-TR"])
        XCTAssertTrue(recognized.uppercased().contains("SNAPSIGHT"), "Got: \(recognized)")
        XCTAssertTrue(recognized.contains("2026"), "Got: \(recognized)")
    }

    private func makeSolidImage(width: Int, height: Int, r: UInt8, g: UInt8, b: UInt8) -> CGImage {
        let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.setFillColor(red: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return ctx.makeImage()!
    }

    private func makeTextImage(text: String, width: Int, height: Int) -> CGImage {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: width, height: height).fill()

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: 36),
            .foregroundColor: NSColor.black
        ]
        (text as NSString).draw(at: NSPoint(x: 32, y: 46), withAttributes: attrs)
        NSGraphicsContext.restoreGraphicsState()
        return rep.cgImage!
    }

    private func pixelSum(_ img: CGImage) -> Int {
        guard let data = img.dataProvider?.data,
              let ptr = CFDataGetBytePtr(data) else { return 0 }
        let len = CFDataGetLength(data)
        var sum = 0
        for i in stride(from: 0, to: len, by: 16) {
            sum &+= Int(ptr[i])
        }
        return sum
    }
}

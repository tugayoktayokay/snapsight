import Foundation
import AppKit
import CoreGraphics
import ImageIO

enum ScreenCaptureRunner {
    static func hasScreenRecordingPermission() -> Bool {
        CGPreflightScreenCaptureAccess()
    }

    @discardableResult
    static func requestScreenRecordingPermission() -> Bool {
        CGRequestScreenCaptureAccess()
    }

    static func openScreenRecordingSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Launches macOS native interactive crosshair capture (`screencapture -i -x`).
    /// Triggers the native macOS Screen Recording prompt on first use if not yet granted.
    static func captureInteractiveRegion() async -> (cgImage: CGImage, tempURL: URL)? {
        if !CGPreflightScreenCaptureAccess() {
            CGRequestScreenCaptureAccess()
        }

        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("SnapSight", isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        let filename = "snap-\(Int(Date().timeIntervalSince1970 * 1000)).png"
        let outURL = tempDir.appendingPathComponent(filename)

        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                proc.arguments = ["-i", "-x", outURL.path]

                do {
                    try proc.run()
                    proc.waitUntilExit()
                } catch {
                    continuation.resume(returning: nil)
                    return
                }

                guard proc.terminationStatus == 0,
                      FileManager.default.fileExists(atPath: outURL.path),
                      let data = try? Data(contentsOf: outURL),
                      let src = CGImageSourceCreateWithData(data as CFData, nil),
                      let cgImage = CGImageSourceCreateImageAtIndex(
                        src,
                        0,
                        [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
                      ) else {
                    try? FileManager.default.removeItem(at: outURL)
                    continuation.resume(returning: nil)
                    return
                }

                // File is fully decoded in memory; safe to delete temp file right away.
                try? FileManager.default.removeItem(at: outURL)
                continuation.resume(returning: (cgImage, outURL))
            }
        }
    }

    static func writePNG(_ image: CGImage, to url: URL) throws {
        let dir = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
            throw NSError(domain: "SnapSight", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not create PNG destination."])
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else {
            throw NSError(domain: "SnapSight", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to save PNG."])
        }
    }

    static func copyImageToClipboard(_ cgImage: CGImage) {
        let nsImage = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.writeObjects([nsImage])
    }

    static func copyTextToClipboard(_ text: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
    }
}

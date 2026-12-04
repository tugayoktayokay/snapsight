import Foundation
import CoreGraphics

public enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case system
    case turkish
    case english

    public var id: String { rawValue }
}

public enum CaptureKind: String, Codable {
    case ocr
    case screenshot
    case pin
}

public struct CaptureRecord: Identifiable, Codable, Equatable {
    public let id: UUID
    public let kind: CaptureKind
    public let createdAt: Date
    public let imagePath: String?
    public let ocrText: String?

    public init(
        id: UUID = UUID(),
        kind: CaptureKind,
        createdAt: Date = Date(),
        imagePath: String? = nil,
        ocrText: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.createdAt = createdAt
        self.imagePath = imagePath
        self.ocrText = ocrText
    }
}

public struct SnapSightSettings: Codable, Equatable {
    public var language: AppLanguage
    public var saveDirectory: String
    public var autoCopyOnSave: Bool
    public var playSounds: Bool
    public var ocrLanguages: [String]

    public init(
        language: AppLanguage = .system,
        saveDirectory: String = SnapSightSettings.defaultSaveDirectory,
        autoCopyOnSave: Bool = true,
        playSounds: Bool = true,
        ocrLanguages: [String] = ["tr-TR", "en-US"]
    ) {
        self.language = language
        self.saveDirectory = saveDirectory
        self.autoCopyOnSave = autoCopyOnSave
        self.playSounds = playSounds
        self.ocrLanguages = ocrLanguages
    }

    public static var defaultSaveDirectory: String {
        let desktop = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
        return (desktop?.appendingPathComponent("SnapSight").path) ?? (NSHomeDirectory() + "/Desktop/SnapSight")
    }
}

public enum AnnotationTool: String, CaseIterable, Identifiable {
    case arrow
    case rectangle
    case blur
    case highlight

    public var id: String { rawValue }
}

public struct AnnotationColor: Equatable, Hashable {
    public let r: CGFloat
    public let g: CGFloat
    public let b: CGFloat
    public let a: CGFloat

    public init(r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat = 1.0) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public static let red = AnnotationColor(r: 0.96, g: 0.26, b: 0.21)
    public static let orange = AnnotationColor(r: 1.0, g: 0.58, b: 0.0)
    public static let yellow = AnnotationColor(r: 1.0, g: 0.84, b: 0.04)
    public static let green = AnnotationColor(r: 0.19, g: 0.82, b: 0.35)
    public static let blue = AnnotationColor(r: 0.04, g: 0.52, b: 1.0)
    public static let white = AnnotationColor(r: 1.0, g: 1.0, b: 1.0)

    public var cgColor: CGColor {
        CGColor(red: r, green: g, blue: b, alpha: a)
    }
}

/// Normalized coordinates (0...1 in image space, top-left origin) so annotations scale cleanly across Retina/window sizes.
public struct AnnotationShape: Identifiable, Equatable {
    public let id: UUID
    public var tool: AnnotationTool
    public var start: CGPoint
    public var end: CGPoint
    public var color: AnnotationColor
    public var lineWidth: CGFloat

    public init(
        id: UUID = UUID(),
        tool: AnnotationTool,
        start: CGPoint,
        end: CGPoint,
        color: AnnotationColor = .red,
        lineWidth: CGFloat = 4.0
    ) {
        self.id = id
        self.tool = tool
        self.start = start
        self.end = end
        self.color = color
        self.lineWidth = lineWidth
    }

    public var normalizedRect: CGRect {
        let minX = min(start.x, end.x)
        let minY = min(start.y, end.y)
        let width = abs(end.x - start.x)
        let height = abs(end.y - start.y)
        return CGRect(x: minX, y: minY, width: width, height: height)
    }
}

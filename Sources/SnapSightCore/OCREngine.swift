import Foundation
import CoreGraphics
import Vision

public enum OCRError: LocalizedError {
    case invalidImage
    case noTextFound

    public var errorDescription: String? {
        switch self {
        case .invalidImage: return "Could not read image for OCR."
        case .noTextFound: return "No readable text found in selection."
        }
    }
}

public enum OCREngine {
    /// Runs 100% local Apple Vision text recognition (Turkish + English by default).
    public static func recognizeText(
        in cgImage: CGImage,
        languages: [String] = ["tr-TR", "en-US"]
    ) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = languages

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])

        let observations = request.results ?? []
        let lines = observations.compactMap { $0.topCandidates(1).first?.string }
        let joined = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !joined.isEmpty else {
            throw OCRError.noTextFound
        }
        return joined
    }
}

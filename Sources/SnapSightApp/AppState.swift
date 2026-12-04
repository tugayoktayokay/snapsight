import Foundation
import SwiftUI
import AppKit
import ServiceManagement
import SnapSightCore

@MainActor
final class AppState: ObservableObject {
    @Published var settings: SnapSightSettings
    @Published var history: [CaptureRecord] = []
    @Published var isBusy: Bool = false {
        didSet { onActivityChanged?(isBusy) }
    }
    @Published var launchAtLogin: Bool = false
    @Published var launchAtLoginError: String?
    @Published var isInApplicationsFolder: Bool = false
    @Published var pinnedCount: Int = 0

    var onActivityChanged: ((Bool) -> Void)?

    private let store = SettingsStore()
    private let historyLimit = 20

    init() {
        self.settings = store.load()
        refreshSystemStatus()
    }

    func refreshSystemStatus() {
        isInApplicationsFolder = Bundle.main.bundlePath.hasPrefix("/Applications/")
        launchAtLogin = Self.readLaunchAtLogin()
        pinnedCount = PinnedWindowManager.shared.activeCount
    }

    func updateSettings(_ transform: (inout SnapSightSettings) -> Void) {
        transform(&settings)
        store.save(settings)
    }

    // MARK: - 1. Instant Region OCR (⌥⇧O)
    func triggerInstantOCR() {
        guard !isBusy else { return }
        let lang = settings.language
        let ocrLangs = settings.ocrLanguages
        isBusy = true

        Task {
            let captured = await ScreenCaptureRunner.captureInteractiveRegion()
            guard let captured else {
                isBusy = false
                return
            }
            defer { try? FileManager.default.removeItem(at: captured.tempURL) }

            await runOCR(on: captured.cgImage, languages: ocrLangs, lang: lang)
            isBusy = false
        }
    }

    // MARK: - 2. Capture & Annotate Editor (⌥⇧S)
    func triggerCaptureAndAnnotate() {
        guard !isBusy else { return }
        let lang = settings.language
        isBusy = true

        Task {
            let captured = await ScreenCaptureRunner.captureInteractiveRegion()
            isBusy = false
            guard let captured else { return }
            defer { try? FileManager.default.removeItem(at: captured.tempURL) }

            AnnotationEditorController.shared.open(
                image: captured.cgImage,
                lang: lang,
                onCopy: { [weak self] finalImage in
                    self?.copyAndRecord(image: finalImage)
                },
                onSave: { [weak self] finalImage in
                    self?.saveAndRecord(image: finalImage)
                },
                onPin: { [weak self] finalImage in
                    self?.pinImage(finalImage)
                },
                onOCR: { [weak self] finalImage in
                    guard let self else { return }
                    Task {
                        await self.runOCR(on: finalImage, languages: self.settings.ocrLanguages, lang: self.settings.language)
                    }
                }
            )
        }
    }

    // MARK: - 3. Capture & Pin Floating Window (⌥⇧P)
    func triggerCaptureAndPin() {
        guard !isBusy else { return }
        isBusy = true

        Task {
            let captured = await ScreenCaptureRunner.captureInteractiveRegion()
            isBusy = false
            guard let captured else { return }
            defer { try? FileManager.default.removeItem(at: captured.tempURL) }

            pinImage(captured.cgImage)
        }
    }

    func closeAllPins() {
        PinnedWindowManager.shared.closeAll()
        pinnedCount = 0
    }

    func copyHistoryText(_ text: String) {
        ScreenCaptureRunner.copyTextToClipboard(text)
        playSound("Pop")
        FloatingHUDController.shared.showToast(
            icon: "checkmark.circle.fill",
            title: L10n.t("Metin panoya kopyalandı", "Text copied to clipboard", lang: settings.language),
            subtitle: String(text.prefix(80))
        )
    }

    func revealFile(_ path: String) {
        let url = URL(fileURLWithPath: path)
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func openSaveFolder() {
        let url = URL(fileURLWithPath: settings.saveDirectory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.open(url)
    }

    func clearHistory() {
        history.removeAll()
    }

    // MARK: - Internal Actions
    private func runOCR(on image: CGImage, languages: [String], lang: AppLanguage) async {
        do {
            let text = try await Task.detached(priority: .userInitiated) {
                try OCREngine.recognizeText(in: image, languages: languages)
            }.value

            ScreenCaptureRunner.copyTextToClipboard(text)
            playSound("Pop")
            appendHistory(CaptureRecord(kind: .ocr, ocrText: text))

            FloatingHUDController.shared.showToast(
                icon: "text.viewfinder",
                title: L10n.t("OCR Metni Kopyalandı", "OCR Text Copied", lang: lang),
                subtitle: String(text.prefix(110)),
                duration: 2.4
            )
        } catch {
            FloatingHUDController.shared.showToast(
                icon: "exclamationmark.triangle.fill",
                title: L10n.t("Metin bulunamadı", "No text recognized", lang: lang),
                subtitle: error.localizedDescription,
                isError: true,
                duration: 2.2
            )
        }
    }

    private func copyAndRecord(image: CGImage) {
        ScreenCaptureRunner.copyImageToClipboard(image)
        playSound("Pop")
        appendHistory(CaptureRecord(kind: .screenshot))
        FloatingHUDController.shared.showToast(
            icon: "doc.on.doc.fill",
            title: L10n.t("Görsel panoya kopyalandı", "Image copied to clipboard", lang: settings.language)
        )
    }

    private func saveAndRecord(image: CGImage) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let fileName = "SnapSight_\(formatter.string(from: Date())).png"
        let url = URL(fileURLWithPath: settings.saveDirectory).appendingPathComponent(fileName)

        do {
            try ScreenCaptureRunner.writePNG(image, to: url)
            if settings.autoCopyOnSave {
                ScreenCaptureRunner.copyImageToClipboard(image)
            }
            playSound("Pop")
            appendHistory(CaptureRecord(kind: .screenshot, imagePath: url.path))
            FloatingHUDController.shared.showToast(
                icon: "checkmark.circle.fill",
                title: L10n.t("Kaydedildi", "Saved", lang: settings.language),
                subtitle: fileName
            )
        } catch {
            FloatingHUDController.shared.showToast(
                icon: "xmark.octagon.fill",
                title: L10n.t("Kaydetme hatası", "Save failed", lang: settings.language),
                subtitle: error.localizedDescription,
                isError: true
            )
        }
    }

    private func pinImage(_ image: CGImage) {
        let lang = settings.language
        PinnedWindowManager.shared.pin(image: image, lang: lang) { [weak self] pinnedCG in
            guard let self else { return }
            Task {
                await self.runOCR(on: pinnedCG, languages: self.settings.ocrLanguages, lang: self.settings.language)
            }
        }
        pinnedCount = PinnedWindowManager.shared.activeCount
        playSound("Tink")
        appendHistory(CaptureRecord(kind: .pin))
    }

    private func appendHistory(_ record: CaptureRecord) {
        history.insert(record, at: 0)
        if history.count > historyLimit {
            history = Array(history.prefix(historyLimit))
        }
    }

    private func playSound(_ name: String) {
        guard settings.playSounds else { return }
        NSSound(named: name)?.play()
    }

    // MARK: - Launch at Login
    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                launchAtLoginError = L10n.t(
                    "Girişte başlatma için uygulamayı /Applications klasörüne taşıyın.",
                    "Move the app to /Applications to enable Launch at Login.",
                    lang: settings.language
                )
            }
        }
        launchAtLogin = Self.readLaunchAtLogin()
    }

    private static func readLaunchAtLogin() -> Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return false
    }
}

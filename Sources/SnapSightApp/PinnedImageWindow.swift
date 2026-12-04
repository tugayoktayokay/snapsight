import AppKit
import SwiftUI
import SnapSightCore

@MainActor
final class PinnedWindowManager {
    static let shared = PinnedWindowManager()
    private var windows: [UUID: NSPanel] = [:]

    func pin(image: CGImage, lang: AppLanguage, onOCR: @escaping (CGImage) -> Void) {
        let id = UUID()
        let scale = NSScreen.main?.backingScaleFactor ?? 2.0
        let naturalW = CGFloat(image.width) / scale
        let naturalH = CGFloat(image.height) / scale

        let maxDim: CGFloat = 520
        let ratio = min(1.0, min(maxDim / max(naturalW, 1), maxDim / max(naturalH, 1)))
        let winW = max(180, naturalW * ratio)
        let winH = max(120, naturalH * ratio)

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: winW, height: winH),
            styleMask: [.borderless, .resizable, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .floating
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.minSize = NSSize(width: 140, height: 90)

        let view = PinnedImageView(
            image: image,
            lang: lang,
            onCopy: {
                ScreenCaptureRunner.copyImageToClipboard(image)
                FloatingHUDController.shared.showToast(
                    icon: "doc.on.doc.fill",
                    title: L10n.t("Sabitlenen görsel kopyalandı", "Pinned image copied", lang: lang)
                )
            },
            onOCR: { onOCR(image) },
            onOpacityChange: { [weak panel] alpha in
                panel?.alphaValue = alpha
            },
            onClose: { [weak self] in
                self?.close(id: id)
            }
        )

        panel.contentView = NSHostingView(rootView: view)

        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let vf = screen.visibleFrame
            let offset = CGFloat((windows.count % 5) * 24)
            let x = vf.maxX - winW - 28 - offset
            let y = vf.maxY - winH - 56 - offset
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }

        windows[id] = panel
        panel.orderFrontRegardless()
    }

    func close(id: UUID) {
        if let panel = windows.removeValue(forKey: id) {
            panel.orderOut(nil)
            panel.close()
        }
    }

    func closeAll() {
        for (_, panel) in windows {
            panel.orderOut(nil)
            panel.close()
        }
        windows.removeAll()
    }

    var activeCount: Int { windows.count }
}

private struct PinnedImageView: View {
    let image: CGImage
    let lang: AppLanguage
    let onCopy: () -> Void
    let onOCR: () -> Void
    let onOpacityChange: (CGFloat) -> Void
    let onClose: () -> Void

    @State private var isHovering = false
    @State private var opacityValue: CGFloat = 1.0

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Image(decorative: image, scale: 1.0)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.accentColor.opacity(isHovering ? 0.85 : 0.35), lineWidth: 1.5)
                )

            if isHovering {
                HStack(spacing: 4) {
                    Button(action: onOCR) {
                        Image(systemName: "text.viewfinder")
                            .font(.system(size: 11, weight: .semibold))
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.plain)
                    .help(L10n.t("Görselden Metin Oku (OCR)", "Extract Text (OCR)", lang: lang))

                    Button(action: onCopy) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 11, weight: .semibold))
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.plain)
                    .help(L10n.t("Kopyala", "Copy", lang: lang))

                    Button(action: toggleOpacity) {
                        Image(systemName: opacityValue < 0.9 ? "circle.lefthalf.filled" : "circle.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.plain)
                    .help(L10n.t("Opaklık (100% / 65%)", "Opacity (100% / 65%)", lang: lang))

                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.red)
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.plain)
                    .help(L10n.t("Kapat", "Close", lang: lang))
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(6)
            }
        }
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                isHovering = hovering
            }
        }
    }

    private func toggleOpacity() {
        opacityValue = opacityValue > 0.8 ? 0.65 : 1.0
        onOpacityChange(opacityValue)
    }
}

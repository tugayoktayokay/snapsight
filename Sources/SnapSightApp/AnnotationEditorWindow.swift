import AppKit
import SwiftUI
import SnapSightCore

@MainActor
final class AnnotationEditorController {
    static let shared = AnnotationEditorController()
    private var window: NSWindow?

    func open(
        image: CGImage,
        lang: AppLanguage,
        onCopy: @escaping (CGImage) -> Void,
        onSave: @escaping (CGImage) -> Void,
        onPin: @escaping (CGImage) -> Void,
        onOCR: @escaping (CGImage) -> Void
    ) {
        window?.close()

        let scale = NSScreen.main?.backingScaleFactor ?? 2.0
        let imgW = CGFloat(image.width) / scale
        let imgH = CGFloat(image.height) / scale
        let winW = max(760, min(1040, imgW + 48))
        let winH = max(440, min(760, imgH + 96))

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: winW, height: winH),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.minSize = NSSize(width: 720, height: 400)
        win.title = L10n.t("SnapSight Düzenleyici", "SnapSight Editor", lang: lang)
        win.isReleasedWhenClosed = false
        win.center()

        let editorView = AnnotationEditorView(
            baseImage: image,
            lang: lang,
            onCopy: { [weak win] rendered in
                onCopy(rendered)
                win?.close()
            },
            onSave: { [weak win] rendered in
                onSave(rendered)
                win?.close()
            },
            onPin: { [weak win] rendered in
                onPin(rendered)
                win?.close()
            },
            onOCR: { rendered in
                onOCR(rendered)
            }
        )

        win.contentView = NSHostingView(rootView: editorView)
        window = win
        win.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }
}

private struct AnnotationEditorView: View {
    let baseImage: CGImage
    let lang: AppLanguage
    let onCopy: (CGImage) -> Void
    let onSave: (CGImage) -> Void
    let onPin: (CGImage) -> Void
    let onOCR: (CGImage) -> Void

    @State private var selectedTool: AnnotationTool = .arrow
    @State private var selectedColor: AnnotationColor = .red
    @State private var shapes: [AnnotationShape] = []
    @State private var draftShape: AnnotationShape?
    @State private var renderedImage: CGImage

    private let palette: [AnnotationColor] = [.red, .orange, .yellow, .green, .blue, .white]

    init(
        baseImage: CGImage,
        lang: AppLanguage,
        onCopy: @escaping (CGImage) -> Void,
        onSave: @escaping (CGImage) -> Void,
        onPin: @escaping (CGImage) -> Void,
        onOCR: @escaping (CGImage) -> Void
    ) {
        self.baseImage = baseImage
        self.lang = lang
        self.onCopy = onCopy
        self.onSave = onSave
        self.onPin = onPin
        self.onOCR = onOCR
        self._renderedImage = State(initialValue: baseImage)
    }

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            canvasArea
        }
        .background(.regularMaterial)
    }

    private var toolbar: some View {
        HStack(spacing: 8) {
            // Compact icon-only drawing tools (never truncate)
            HStack(spacing: 4) {
                toolButton(.arrow, icon: "arrow.up.right", help: L10n.t("Ok", "Arrow", lang: lang))
                toolButton(.rectangle, icon: "rectangle", help: L10n.t("Kutu", "Box", lang: lang))
                toolButton(.blur, icon: "eye.slash.fill", help: L10n.t("Sansür (Blur)", "Blur Redact", lang: lang))
                toolButton(.highlight, icon: "highlighter", help: L10n.t("Vurgula", "Highlight", lang: lang))
            }

            Divider().frame(height: 18)

            // Colors
            HStack(spacing: 5) {
                ForEach(palette, id: \.self) { color in
                    Circle()
                        .fill(Color(cgColor: color.cgColor))
                        .frame(width: 15, height: 15)
                        .overlay(
                            Circle()
                                .stroke(Color.primary, lineWidth: selectedColor == color ? 2 : 0.5)
                        )
                        .onTapGesture { selectedColor = color }
                }
            }

            Divider().frame(height: 18)

            Button(action: undoLast) {
                Image(systemName: "arrow.uturn.backward")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(shapes.isEmpty)
            .keyboardShortcut("z", modifiers: [.command])
            .help(L10n.t("Geri Al (⌘Z)", "Undo (⌘Z)", lang: lang))

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                Button(action: { onOCR(renderedImage) }) {
                    Label("OCR", systemImage: "text.viewfinder")
                        .fixedSize(horizontal: true, vertical: false)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button(action: { onPin(renderedImage) }) {
                    Label(L10n.t("Sabitle", "Pin", lang: lang), systemImage: "pin.fill")
                        .fixedSize(horizontal: true, vertical: false)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button(action: { onSave(renderedImage) }) {
                    Label(L10n.t("Kaydet", "Save", lang: lang), systemImage: "square.and.arrow.down")
                        .fixedSize(horizontal: true, vertical: false)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .keyboardShortcut("s", modifiers: [.command])

                Button(action: { onCopy(renderedImage) }) {
                    Label(L10n.t("Kopyala", "Copy", lang: lang), systemImage: "doc.on.doc.fill")
                        .fixedSize(horizontal: true, vertical: false)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .keyboardShortcut("c", modifiers: [.command])
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func toolButton(_ tool: AnnotationTool, icon: String, help: String) -> some View {
        let active = selectedTool == tool
        return Button {
            selectedTool = tool
        } label: {
            Image(systemName: icon)
                .font(.system(size: 12.5, weight: active ? .bold : .medium))
                .foregroundStyle(active ? Color.white : Color.primary.opacity(0.85))
                .frame(width: 28, height: 22)
                .background(active ? AnyShapeStyle(Color.accentColor.gradient) : AnyShapeStyle(Color.primary.opacity(0.08)))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private var canvasArea: some View {
        GeometryReader { geo in
            let fitted = fittedRect(in: geo.size)
            ZStack {
                Color.primary.opacity(0.04)
                ZStack {
                    Image(decorative: renderedImage, scale: 1.0)
                        .resizable()
                        .frame(width: fitted.width, height: fitted.height)
                        .overlay(
                            Rectangle()
                                .stroke(Color.white.opacity(0.18), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.3), radius: 10, y: 3)

                    if let draft = draftShape {
                        draftOverlay(draft, size: fitted.size)
                    }
                }
                .frame(width: fitted.width, height: fitted.height)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 6)
                        .onChanged { value in
                            let start = normalize(value.startLocation, in: fitted.size)
                            let current = normalize(value.location, in: fitted.size)
                            draftShape = AnnotationShape(
                                tool: selectedTool,
                                start: start,
                                end: current,
                                color: selectedTool == .highlight ? .yellow : selectedColor,
                                lineWidth: 4.0
                            )
                        }
                        .onEnded { value in
                            let start = normalize(value.startLocation, in: fitted.size)
                            let end = normalize(value.location, in: fitted.size)
                            let shape = AnnotationShape(
                                tool: selectedTool,
                                start: start,
                                end: end,
                                color: selectedTool == .highlight ? .yellow : selectedColor,
                                lineWidth: 4.0
                            )
                            draftShape = nil
                            shapes.append(shape)
                            rebuildRenderedImage()
                        }
                )
            }
        }
    }

    @ViewBuilder
    private func draftOverlay(_ shape: AnnotationShape, size: CGSize) -> some View {
        let rect = CGRect(
            x: shape.normalizedRect.minX * size.width,
            y: shape.normalizedRect.minY * size.height,
            width: shape.normalizedRect.width * size.width,
            height: shape.normalizedRect.height * size.height
        )
        switch shape.tool {
        case .rectangle:
            Rectangle()
                .stroke(Color(cgColor: shape.color.cgColor), lineWidth: 2.5)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
        case .blur:
            Rectangle()
                .fill(Color.black.opacity(0.35))
                .overlay(Rectangle().stroke(Color.white, style: StrokeStyle(lineWidth: 1.5, dash: [4])))
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
        case .highlight:
            Rectangle()
                .fill(Color.yellow.opacity(0.35))
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
        case .arrow:
            Path { path in
                path.move(to: CGPoint(x: shape.start.x * size.width, y: shape.start.y * size.height))
                path.addLine(to: CGPoint(x: shape.end.x * size.width, y: shape.end.y * size.height))
            }
            .stroke(Color(cgColor: shape.color.cgColor), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
    }

    private func undoLast() {
        guard !shapes.isEmpty else { return }
        shapes.removeLast()
        rebuildRenderedImage()
    }

    private func rebuildRenderedImage() {
        renderedImage = ImageAnnotator.render(base: baseImage, shapes: shapes)
    }

    private func fittedRect(in container: CGSize) -> CGRect {
        let pad: CGFloat = 24
        let availW = max(100, container.width - pad * 2)
        let availH = max(100, container.height - pad * 2)
        let imgW = CGFloat(baseImage.width)
        let imgH = CGFloat(baseImage.height)
        let scale = min(availW / max(imgW, 1), availH / max(imgH, 1))
        let w = imgW * scale
        let h = imgH * scale
        return CGRect(x: (container.width - w) / 2, y: (container.height - h) / 2, width: w, height: h)
    }

    private func normalize(_ pt: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(
            x: min(max(pt.x / max(size.width, 1), 0), 1),
            y: min(max(pt.y / max(size.height, 1), 0), 1)
        )
    }
}

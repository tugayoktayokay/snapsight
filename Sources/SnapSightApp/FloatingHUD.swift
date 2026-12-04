import AppKit
import SwiftUI

@MainActor
final class FloatingHUDController {
    static let shared = FloatingHUDController()

    private var panel: NSPanel?
    private var dismissWork: DispatchWorkItem?

    func showToast(icon: String, title: String, subtitle: String? = nil, isError: Bool = false, duration: TimeInterval = 2.0) {
        dismissWork?.cancel()

        let content = ToastCardView(icon: icon, title: title, subtitle: subtitle, isError: isError)
        let hosting = NSHostingView(rootView: content)
        hosting.setFrameSize(hosting.fittingSize)

        let width = max(250, min(420, hosting.fittingSize.width))
        let height = max(48, hosting.fittingSize.height)

        let p: NSPanel
        if let existing = panel {
            p = existing
        } else {
            p = NSPanel(
                contentRect: NSRect(x: 0, y: 0, width: width, height: height),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            p.isOpaque = false
            p.backgroundColor = .clear
            p.level = .statusBar
            p.hasShadow = true
            p.ignoresMouseEvents = true
            p.collectionBehavior = [.canJoinAllSpaces, .transient, .fullScreenAuxiliary]
            panel = p
        }

        p.contentView = hosting
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let vf = screen.visibleFrame
            let x = vf.midX - width / 2
            let y = vf.maxY - height - 24
            p.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
        }
        p.orderFrontRegardless()

        let work = DispatchWorkItem { [weak self] in
            self?.panel?.orderOut(nil)
        }
        dismissWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
    }
}

private struct ToastCardView: View {
    let icon: String
    let title: String
    let subtitle: String?
    let isError: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(isError ? .red : .accentColor)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .lineLimit(1)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 4)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(minWidth: 250, maxWidth: 420)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.primary.opacity(0.12), lineWidth: 1)
        )
    }
}

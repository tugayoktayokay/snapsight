import SwiftUI
import AppKit
import SnapSightCore

struct PopoverView: View {
    @ObservedObject var state: AppState
    let onDismissPopover: () -> Void

    @State private var selectedTab: Tab = .capture

    enum Tab: Hashable {
        case capture, settings, about
    }

    private var lang: AppLanguage { state.settings.language }

    var body: some View {
        VStack(spacing: 0) {
            header
            UpdateBannerView(isTurkish: L10n.isTurkish(lang))
            Divider()

            Group {
                switch selectedTab {
                case .capture: mainView
                case .settings: settingsView
                case .about: aboutView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()
            footer
        }
        .frame(width: 410, height: 480)
        .background(.thickMaterial)
        .scrollIndicators(.hidden)
    }

    // MARK: - Header
    private var header: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))

                Text("SnapSight")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)

                Spacer()

                if state.pinnedCount > 0 {
                    Button {
                        state.closeAllPins()
                    } label: {
                        Text("\(state.pinnedCount) Pin ✕")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(Color.accentColor.gradient, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .help(L10n.t("Tüm sabitlenenleri kapat", "Close all pinned images", lang: lang))
                }
            }

            HStack(spacing: 6) {
                tabPill(.capture, icon: "viewfinder", title: L10n.t("Yakala", "Capture", lang: lang))
                tabPill(.settings, icon: "slider.horizontal.3", title: L10n.t("Ayarlar", "Settings", lang: lang))
                tabPill(.about, icon: "info.circle", title: L10n.t("Hakkında", "About", lang: lang))
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    private func tabPill(_ target: Tab, icon: String, title: String) -> some View {
        let active = selectedTab == target
        return Button {
            selectedTab = target
        } label: {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 10.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 11, weight: active ? .semibold : .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .background(active ? AnyShapeStyle(Color.accentColor.gradient) : AnyShapeStyle(Color.primary.opacity(0.06)))
            .foregroundStyle(active ? Color.white : Color.primary.opacity(0.82))
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        HStack {
            Text("v\(UpdateManager.shared.currentVersion)")
                .font(.system(size: 10.5, design: .monospaced))
                .foregroundStyle(.primary.opacity(0.65))
            Spacer()
            Button(L10n.t("Çıkış", "Quit", lang: lang)) {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.primary.opacity(0.75))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    // MARK: - Main View
    private var mainView: some View {
        VStack(spacing: 10) {
            // 3 Primary Actions
            VStack(spacing: 7) {
                actionRow(
                    icon: "text.viewfinder",
                    color: .blue,
                    title: L10n.t("Anında Ekran OCR", "Instant Screen OCR", lang: lang),
                    subtitle: L10n.t("Bölge seç, yazıyı anında panoya kopyala", "Select region, copy text instantly (TR+EN)", lang: lang),
                    shortcut: "⌥⇧O"
                ) {
                    onDismissPopover()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        state.triggerInstantOCR()
                    }
                }

                actionRow(
                    icon: "pencil.and.outline",
                    color: .orange,
                    title: L10n.t("Yakala & Düzenle", "Capture & Annotate", lang: lang),
                    subtitle: L10n.t("Ok, kutu, sansür (blur), vurgula, kaydet", "Arrow, box, blur redaction, highlight, save", lang: lang),
                    shortcut: "⌥⇧S"
                ) {
                    onDismissPopover()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        state.triggerCaptureAndAnnotate()
                    }
                }

                actionRow(
                    icon: "pin.fill",
                    color: .purple,
                    title: L10n.t("Yakala & Ekrana Sabitle", "Capture & Pin to Screen", lang: lang),
                    subtitle: L10n.t("Her pencerenin üstünde yüzen referans", "Always-on-top floating reference window", lang: lang),
                    shortcut: "⌥⇧P"
                ) {
                    onDismissPopover()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        state.triggerCaptureAndPin()
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)

            Divider().opacity(0.4)

            // Recent History
            HStack {
                Text(L10n.t("Son İşlemler", "Recent Activity", lang: lang))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                Spacer()
                if !state.history.isEmpty {
                    Button(L10n.t("Temizle", "Clear", lang: lang)) {
                        state.clearHistory()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5))
                    .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 14)

            if state.history.isEmpty {
                VStack(spacing: 6) {
                    Spacer()
                    Image(systemName: "sparkles.rectangle.stack")
                        .font(.system(size: 24))
                        .foregroundColor(.secondary.opacity(0.5))
                    Text(L10n.t("Henüz yakalama yok — kısayolla hemen dene", "No captures yet — try a shortcut", lang: lang))
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(state.history) { item in
                            historyRow(item)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                }
            }
        }
    }

    private func actionRow(
        icon: String,
        color: Color,
        title: String,
        subtitle: String,
        shortcut: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 30, height: 30)
                    .background(color.gradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(.primary.opacity(0.72))
                        .lineLimit(1)
                }

                Spacer()

                Text(shortcut)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(.primary.opacity(0.85))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func historyRow(_ item: CaptureRecord) -> some View {
        HStack(spacing: 8) {
            Image(systemName: item.kind == .ocr ? "text.viewfinder" : (item.kind == .pin ? "pin.fill" : "photo"))
                .font(.system(size: 11))
                .foregroundColor(.accentColor)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 1) {
                if let text = item.ocrText {
                    Text(text)
                        .font(.system(size: 11))
                        .lineLimit(2)
                } else if let path = item.imagePath {
                    Text((path as NSString).lastPathComponent)
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                } else {
                    Text(item.kind == .pin
                         ? L10n.t("Ekrana sabitlendi", "Pinned to screen", lang: lang)
                         : L10n.t("Panoya kopyalandı", "Copied to clipboard", lang: lang))
                        .font(.system(size: 11))
                }
                Text(item.createdAt, style: .time)
                    .font(.system(size: 9.5))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if let text = item.ocrText {
                Button {
                    state.copyHistoryText(text)
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .help(L10n.t("Tekrar Kopyala", "Copy Again", lang: lang))
            } else if let path = item.imagePath {
                Button {
                    state.revealFile(path)
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .help(L10n.t("Finder'da Göster", "Reveal in Finder", lang: lang))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Settings
    private var settingsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.t("Genel", "General", lang: lang))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)

                    Picker(L10n.t("Dil", "Language", lang: lang), selection: Binding(
                        get: { state.settings.language },
                        set: { val in state.updateSettings { $0.language = val } }
                    )) {
                        Text(L10n.t("Sistem", "System", lang: lang)).tag(AppLanguage.system)
                        Text("Türkçe").tag(AppLanguage.turkish)
                        Text("English").tag(AppLanguage.english)
                    }
                    .pickerStyle(.segmented)

                    Toggle(L10n.t("Kaydederken panoya da kopyala", "Also copy to clipboard on Save", lang: lang), isOn: Binding(
                        get: { state.settings.autoCopyOnSave },
                        set: { val in state.updateSettings { $0.autoCopyOnSave = val } }
                    ))
                    .font(.system(size: 11.5))

                    Toggle(L10n.t("Ses efektleri", "Sound effects", lang: lang), isOn: Binding(
                        get: { state.settings.playSounds },
                        set: { val in state.updateSettings { $0.playSounds = val } }
                    ))
                    .font(.system(size: 11.5))

                    Toggle(L10n.t("Mac açılışında başlat", "Launch at Login", lang: lang), isOn: Binding(
                        get: { state.launchAtLogin },
                        set: { state.setLaunchAtLogin($0) }
                    ))
                    .font(.system(size: 11.5))

                    if let err = state.launchAtLoginError {
                        Text(err)
                            .font(.system(size: 10))
                            .foregroundColor(.orange)
                    }
                }

                Divider().opacity(0.4)

                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.t("Kayıt Klasörü", "Save Folder", lang: lang))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)

                    HStack {
                        Text(state.settings.saveDirectory)
                            .font(.system(size: 10.5, design: .monospaced))
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .foregroundColor(.secondary)
                        Spacer()
                        Button(L10n.t("Aç", "Open", lang: lang)) {
                            state.openSaveFolder()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    }
                }

                Divider().opacity(0.4)

                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.t("İzinler", "Permissions", lang: lang))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)

                    HStack {
                        Text(L10n.t("Ekran Kaydı (OCR & Yakalama)", "Screen Recording (OCR & Capture)", lang: lang))
                            .font(.system(size: 11.5))
                        Spacer()
                        Button(L10n.t("Ayarları Aç", "Open Settings", lang: lang)) {
                            ScreenCaptureRunner.openScreenRecordingSettings()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    }
                }

                Divider().opacity(0.4)

                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t("Kısayollar", "Global Shortcuts", lang: lang))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)
                    shortcutInfo(L10n.t("Anında OCR", "Instant OCR", lang: lang), "⌥ ⇧ O")
                    shortcutInfo(L10n.t("Yakala & Düzenle", "Capture & Annotate", lang: lang), "⌥ ⇧ S")
                    shortcutInfo(L10n.t("Ekrana Sabitle", "Capture & Pin", lang: lang), "⌥ ⇧ P")
                }
            }
            .padding(14)
        }
    }

    private func shortcutInfo(_ label: String, _ keys: String) -> some View {
        HStack {
            Text(label).font(.system(size: 11.5))
            Spacer()
            Text(keys)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 4))
        }
    }

    // MARK: - About
    private var aboutView: some View {
        VStack(spacing: 10) {
            Spacer()
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 36))
                .foregroundColor(.accentColor)
            Text("SnapSight v1.0.0")
                .font(.system(size: 15, weight: .bold))
            Text(L10n.t(
                "Hızlı, %100 yerel Apple Vision OCR, ekran görüntüsü düzenleyici (ok, kutu, sansür) ve ekrana sabitleme aracı.",
                "Fast, 100% local Apple Vision OCR, screenshot annotator (arrow, box, blur redaction), and floating pin tool.",
                lang: lang
            ))
            .font(.system(size: 11.5))
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)

            UpdateCheckButton(isTurkish: L10n.isTurkish(lang))

            Text("MIT License • Tugay Oktay Okay")
                .font(.system(size: 10.5))
                .foregroundColor(.secondary)
            Spacer()
        }
    }
}

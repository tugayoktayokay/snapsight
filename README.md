<p align="center">
  <img src="assets/hero.png" alt="SnapSight — macOS Screenshot Annotator, Offline OCR & Floating Pins" width="100%" />
</p>

<p align="center">
  <a href="https://github.com/tugayoktayokay/snapsight/releases/latest">
    <img src="https://img.shields.io/github/v/release/tugayoktayokay/snapsight?style=for-the-badge&color=f97316&label=Download" alt="Download Latest Release" />
  </a>
  <img src="https://img.shields.io/badge/macOS-13%2B-1c1c1e?style=for-the-badge&logo=apple" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/Swift-Native-f05138?style=for-the-badge&logo=swift&logoColor=white" alt="Native Swift" />
  <img src="https://img.shields.io/badge/License-MIT-34c759?style=for-the-badge" alt="MIT License" />
</p>

# SnapSight

**Lightweight, 100% local native Swift macOS screenshot annotator, offline Apple Vision OCR & always-on-top floating pins.**  
An open-source, MIT-licensed alternative to CleanShot X & Shottr — zero cloud, zero telemetry, ~15 MB RAM.

---

## Features

| Shortcut | Action | Description |
| :--- | :--- | :--- |
| **`⌥⇧O`** | **Instant Screen OCR** | Select any region on screen (error dialogs, videos, PDFs, images) → recognizes Turkish & English text locally via Apple Vision and copies straight to clipboard. |
| **`⌥⇧S`** | **Capture & Annotate** | Draw arrows, rectangles, pixelate/blur sensitive data (IBANs, tokens, emails), highlight → Copy (`⌘C`), Save (`⌘S`), OCR, or Pin. |
| **`⌥⇧P`** | **Capture & Pin** | Float any screen region above all windows (including full-screen spaces) with hover controls for OCR, Copy, Opacity, and Close. |

- **Translucent Native UI:** `.thickMaterial` macOS glass popover with built-in GitHub Release update checker.
- **Bilingual:** Automatic Turkish & English support.

---

## Install

1. Download `SnapSight-1.0.0-macos.dmg` from **[GitHub Releases](https://github.com/tugayoktayokay/snapsight/releases)**.
2. Drag **SnapSight.app** into `/Applications`.

> **First launch (macOS Gatekeeper):** This free MIT open-source build is not notarized with a paid Apple Developer ID. If macOS warns on first launch, run once in Terminal:
> ```bash
> xattr -cr /Applications/SnapSight.app
> ```

## Build from Source

```bash
git clone https://github.com/tugayoktayokay/snapsight.git
cd snapsight
swift test
./scripts/package_app.sh
```

## License

MIT © [Tugay Oktay Okay](https://github.com/tugayoktayokay)

# SnapSight

Lightweight, 100% local, native Swift macOS menu-bar utility for **Instant Screen OCR (Apple Vision)**, **Quick Screenshot Annotation (Arrow, Box, Blur Redaction, Highlight)**, and **Always-on-Top Floating Pins**.

An open-source, MIT-licensed alternative to CleanShot X & Shottr — zero cloud, zero telemetry, ~15 MB RAM.

## Features
- **`⌥⇧O` Instant Screen OCR**: Select any region on screen (error dialogs, videos, PDFs, images) → recognizes Turkish & English text locally via Apple Vision and copies straight to clipboard.
- **`⌥⇧S` Capture & Annotate**: Select a region → draw arrows, rectangles, pixelate/blur sensitive data (IBANs, tokens, emails), highlight → Copy (`⌘C`), Save (`⌘S`), OCR, or Pin.
- **`⌥⇧P` Capture & Pin**: Float any screen region above all windows (including full-screen spaces) with hover controls for OCR, Copy, Opacity toggle, and Close.
- **Bilingual UI**: Automatic Turkish & English support.

## Install
1. Download `SnapSight-1.0.0-macos.dmg` from [Releases](https://github.com/tugayoktayokay/snapsight/releases).
2. Drag `SnapSight.app` into `/Applications`.
3. Because releases are ad-hoc signed (open-source, no paid Apple notarization), if macOS Gatekeeper warns on first launch, run:
```bash
xattr -cr /Applications/SnapSight.app
```

## Build from Source
```bash
swift test
./scripts/package_app.sh
```

## License
MIT License — free for personal and commercial use.

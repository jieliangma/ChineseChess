# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
Scripts/fetch-engine.sh                                       # download/build pinned Pikafish + NNUE into Vendor/Pikafish (network, several minutes)
xcodebuild -project Yi.xcodeproj -scheme Yi build             # build the app, library modules, and tests
xcodebuild -project Yi.xcodeproj -scheme Yi test              # run tests; engine integration tests skip when Pikafish is absent
Scripts/build-app.sh                                          # assemble a signed dist/弈.app bundle
Scripts/make-icon.swift                                       # regenerate Resources/AppIcon.icns from AppIcon.iconset
```

## Architecture

- `Yi.xcodeproj` — Xcode project: static library targets `XiangqiCore`, `XiangqiEngine`, `XiangqiGame`; the `Yi` macOS app target; and three XCTest bundles under the shared `Yi` scheme. Source directories are file-system synchronized groups, so new files are picked up automatically.
- `Sources/XiangqiCore` — pure rules engine: board, square, piece, move generation, attacks, Chinese notation, game state.
- `Sources/XiangqiEngine` — UCI protocol parsing plus the `UCIEngine` subprocess client (pipes, async).
- `Sources/XiangqiGame` — difficulty presets, persisted settings, engine location, hardware detection, move sounds, `GameViewModel` game flow.
- `Sources/XiangqiApp` — SwiftUI app (board, pieces, sidebar, settings, overlays).
- `Resources/` — `Info.plist`, app icon, screenshot; `THIRD_PARTY_NOTICES.md` is bundled as an app resource.
- `Tests/` — Perft, notation, rules, UCI, view-model, and real-engine integration tests.
- `Scripts/bundle-engine.sh` — Xcode build-phase script that copies and signs Pikafish into the app bundle when `Vendor/Pikafish` is present.

## Conventions

- License: GPL-3.0; keep third-party notices in `THIRD_PARTY_NOTICES.md` accurate.
- Never commit `Vendor/Pikafish/pikafish`, `pikafish.nnue`, `SHA256SUMS`, `dist/`, or `.build/`.
- Commit messages follow Conventional Commits.
- New behavior needs tests; run `xcodebuild -project Yi.xcodeproj -scheme Yi test` before finishing.

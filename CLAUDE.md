# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run

```bash
# Generate Xcode project from project.yml (required after adding/removing files)
xcodegen generate

# Build (use derivedDataPath to avoid colon-in-path issues)
xcodebuild -project RECOLCT.xcodeproj -scheme RECOLCT -sdk iphonesimulator -arch arm64 -derivedDataPath /tmp/recolct-build build

# Install & launch on simulator
xcrun simctl install booted "/tmp/recolct-build/Build/Products/Debug-iphonesimulator/RE:COLCT.app"
xcrun simctl launch booted com.ryuichi.recolct
```

**Important:** The directory name contains a colon (`RE:COLCT`), which breaks default xcodebuild derived data paths. Always use `-derivedDataPath /tmp/recolct-build`. The `-destination` flag also fails; use `-sdk iphonesimulator -arch arm64` instead.

## Architecture

**Swift 6 + SwiftUI + SwiftData**, targeting **iOS 26**, dark mode only.

### Data Flow
- **Models**: SwiftData `@Model` classes (Photo, Photobook, Exhibition, Photographer, Tag)
- **Services**: Actor-isolated singletons for file I/O (`ImageStorageService`, `DocumentStorageService`, `ImageCache`, `ThumbnailService`)
- **Views**: Query data directly with `@Query`, mutate via `@Environment(\.modelContext)`
- No dedicated ViewModel classes — services + `@Observable` (e.g., `ImportService`) handle state

### Navigation
Three-tab layout via custom `CustomTabBar` in `ContentView.swift`. Each tab wraps its own `NavigationStack`. Navigation bar is hidden on root views (`.navigationBarHidden(true)`) — titles are rendered inline to avoid iOS 26 Liquid Glass interference.

### Storage Layout (Documents/)
```
Documents/Images/       — original photos (UUID.jpg)
Documents/Thumbnails/   — 600px thumbnails (thumb_UUID.jpg)
Documents/Documents/    — PDF/ePub files (UUID.pdf)
Documents/Covers/       — book cover images (cover_UUID.jpg)
```

### Key Relationships
```
Photo ←M:N→ Exhibition, Tag     Photo ←M:1→ Photographer
Photobook ←M:N→ Tag             Photobook ←M:1→ Photographer
```

## Design System

**Swiss Brutalism**: pure black `#000000` background, Klein Blue `#1B3FE0` accent, no rounded corners, 2pt grid gaps. Defined in `Design/Theme.swift` and `Design/Typography.swift`.

- Typography: `Font.reHeadline`, `.reBody`, `.reLabel` (mono, uppercase, tracked) via `.reLabelStyle()` modifier
- Layout: `WaterfallLayout` (custom `Layout` protocol) for Gallery, standard `LazyVGrid` elsewhere
- Animations: `RETheme.Anim.heroSpring`, `.quickFade`, `.mediumFade`; `.staggeredAppear(index:)` modifier
- iOS 26: `.glassEffect(.regular.interactive())` on overlay buttons, `.navigationTransition(.zoom)` for photo detail

## Conventions

- Colors use `Color(hex: UInt)` extension from `Extensions/Color+Hex.swift`
- Image loading: `AsyncThumbnailImage` / `AsyncFullImage` / `AsyncCoverImage` — all cache via `ImageCache` actor
- ePub parsing uses a custom pure-Swift ZIP reader (no external dependencies) in `EPubParserService`
- `RECOLCTApp.seedOrphanedDocuments()` auto-creates SwiftData records for PDF/ePub files found on disk without matching DB entries — used for development/testing

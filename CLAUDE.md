# Magic Pics — code map

macOS SwiftUI app (Swift 6.2, macOS 14+, no dependencies). Re-encodes photos at full resolution and
replaces the original (it goes to the Trash) only when the result is ≥ 10% smaller and passes the quality check.

`swift build` · `swift test` · `./build.sh` (universal app bundle → `build/Magic Pics.app`)

## Where things are

Find code here, then read only the file (or symbol) you need. Paths are under `Sources/MagicPics/`.

```
App/MagicPicsApp.swift          @main scenes: main Window, MenuBarExtra, Settings
App/AppDelegate.swift           AppDelegate — owns the BatchModel; quitting waits for running files (stop())
UI/ContentView.swift            main window: path field, format picker, drop target, confirm dialog, results list
UI/JobRow.swift                 one result row: size change, skip reason or error, Show in Finder
UI/TrayMenu.swift               menu-bar menu: progress, open window, settings, quit
UI/SettingsView.swift           language picker (per-app AppleLanguages override)
Batch/Job.swift                 Job, Job.Status (isWaiting, isFinished, saved)
Batch/BatchModel.swift          BatchModel — scan → confirm(format:) → worker pool (workers) → stop()
Engine/OutputFormat.swift       OutputFormat (.heic / .jpeg), candidates: (type, ext, quality), smallest first
Engine/Optimizer.swift          optimize(_:format:discard:) → Outcome; CompressError; minSavings; fileSize
Engine/QualityCheck.swift       Reference.isIndistinguishable(from:) — PSNR overall + per 32×32 tile; minPSNR, minTilePSNR
Engine/ContainerCheck.swift     inspectContainer(_:type:) → Container (.clean / .extraData / .truncated), JPEG + HEIF walk
FileSystem/ImageScanner.swift   imageFiles(in:) — recursive, skips hidden files and packages
FileSystem/PathInput.swift      parsePath(_:) — typed or pasted path → URL
FileSystem/ProcessedMark.swift  isMarkedProcessed(_:), markProcessed(_:) — xattr `app.picpress.optimized`
FileSystem/SafeReplace.swift    replace(_:with:at:discard:), moveToTrash(_:), ReplaceError — atomic, exFAT/FAT fallback
```

Tests mirror this tree under `Tests/MagicPicsTests/` (`Engine/OptimizerTests.swift`, …). Shared fixtures —
`Bitmap`, `tempDir()`, `fakeTrash(in:)`, `writeImage`, `cgImage`, `properties` — are in `Support/TestImages.swift`.
UI strings: `Localization/en.lproj/Localizable.strings`. App icon generator: `Icon/make-icon.swift`.

## Rules

- **Dependencies point down: App → UI → Batch → Engine → FileSystem.** Batch, Engine and FileSystem never
  import SwiftUI or AppKit, so the engine stays testable without a window. `CodeMapTests` checks those imports;
  calls going up a layer are not checked, so keep them out in review.
- **One main type or entry point per file; private helpers stay beside their only caller.** A new or renamed
  source file gets a line in the map above, or `CodeMapTests` fails.
- **Each file imports every module it uses** (`MemberImportVisibility` in `Package.swift`), so a file compiles
  and reads on its own.
- **Korean is the source language for UI strings.** Every Korean literal is a lookup key: add its English to
  `Localization/en.lproj/Localizable.strings`, or `LocalizationTests` fails. `Text(verbatim:)` is never translated.
- **Never rename the `app.picpress.optimized` xattr**: files processed before would be re-encoded.

# PC Translate

Windows 10/11 x64, Windows PowerShell 5.1 required. Setup installs automatically for the current user; hold Shift at launch for custom options. Missing supported OCR packs are requested via Windows Update on first capture (requires administrator approval). Run `PCTranslate-Setup.exe` without renaming it. Choose a writable per-user directory. Close existing copies before reinstalling. The installed `PCTranslate.exe` uses its filename to select application mode.

Select an installed OCR language and translation target. Ctrl+Alt+T captures the entire virtual desktop, including other monitors. OCR runs locally; recognized text goes to Google's unofficial translation endpoint over HTTPS and may appear in service logs. Avoid sensitive screens. The endpoint may throttle or stop working. Results appear as plain text, not an overlay. Click the tray icon to restore, close the window to exit.

To remove, exit, delete PCTranslate.exe and PC Translate shortcuts from shell:Programs, shell:Startup and Desktop, then delete %LOCALAPPDATA%\PCTranslate.languages.

Rebuild with Python 3 and Zig 0.13 on PATH: `sh build.sh`. The launcher embeds app.ps1 and runs a temporary UTF-8 BOM copy under Windows PowerShell. Unsigned build. Test installation, tray startup, OCR and network translation on Windows before distribution.

## Updates
Download only PCTranslate-Setup.exe from GitHub Releases. Click تحديث التطبيق to check the latest public stable release, download and verify its GitHub SHA-256 digest, replace the installed executable and restart. Close duplicate instances first. No background polling. For each release bump $version in app.ps1, rebuild and publish the installer with matching vX.Y.Z tag.

### 1.1.0
Choose the source language explicitly: it controls both OCR and translation. Correct recognition errors in the right pane and retranslate without capturing again. Shortcut dropdowns save immediately to `%LOCALAPPDATA%\PCTranslate.keys`. Pick an unused combination: polling does not reserve or suppress other applications' shortcuts.

### 1.2.0
Enable تحديد منطقة بالسحب before using the button or shortcut. Drag over the frozen desktop; Escape or right-click cancels. Only the crop is recognized. The optional overlay sends additional batches of individual words to Google; translations may differ from contextual text. Hold the mouse button for the original and double-click to toggle native size. The last capture is kept in memory until replaced or closed. Preview again repeats word translation requests.

### 1.2.1
Image-only results replace the two text panes. After capture, the translated screenshot opens maximized and remains in the main window after Escape. Click it to reopen without another network request. Region selection still works.

### 1.3.0
Closing the main window hides it. Left-click the tray icon to restore or right-click and choose خروج نهائي to stop the application before reinstalling. OCR now scales the input, groups nearby fragments and joins likely wrapped prose before translation. Arabic is rendered right-to-left in the combined area. Grouping is heuristic and may misinterpret closely spaced columns.

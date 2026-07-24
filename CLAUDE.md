# CLAUDE.md — Pinnacle: Agentic Build Guide

> This file is the primary instruction set for any AI agent building Pinnacle.
> Read this file first, then PRD.md, then ARCHITECTURE.md, then DESIGN.md — in that order.

---

## What Is Pinnacle?

Pinnacle is a Windows desktop utility that lets users **pin any running application window** to always stay on top of all other windows, in a resizable, semi-transparent PiP (Picture-in-Picture) style overlay. Think of it as a universal PiP mode for any Windows app — Prime Video, Spotify, a terminal, a PDF viewer, anything.

---

## Project Structure (Target)

```
Pinnacle/
├── Pinnacle.sln
├── Pinnacle/
│   ├── App.xaml
│   ├── App.xaml.cs
│   ├── MainWindow.xaml              ← System tray + invisible host window
│   ├── MainWindow.xaml.cs
│   ├── Views/
│   │   ├── WindowPickerView.xaml    ← Popup to pick which window to pin
│   │   └── PinnedOverlayView.xaml  ← The PiP chrome/controls overlay
│   ├── ViewModels/
│   │   ├── WindowPickerViewModel.cs
│   │   └── PinnedOverlayViewModel.cs
│   ├── Services/
│   │   ├── WindowEnumerationService.cs  ← Enumerates open windows via Win32
│   │   ├── HotkeyService.cs             ← Registers global hotkeys
│   │   ├── WindowPinService.cs          ← Calls SetWindowPos HWND_TOPMOST
│   │   └── ThumbnailService.cs          ← DWM thumbnail for preview
│   ├── Models/
│   │   └── WindowInfo.cs               ← HWND, title, icon, process name
│   ├── Helpers/
│   │   ├── NativeMethods.cs            ← All P/Invoke declarations
│   │   └── IconHelper.cs               ← Extract window icons
│   ├── Assets/
│   │   ├── icon.ico                    ← Tray icon
│   │   └── icon_pinned.ico             ← Tray icon when a window is pinned
│   └── Resources/
│       └── Styles.xaml                 ← Shared WPF styles
├── README.md
└── .gitignore
```

---

## Build Environment

| Requirement       | Value                          |
|-------------------|-------------------------------|
| Language          | C# 11                         |
| Framework         | .NET 8 (Windows target)       |
| UI Framework      | WPF (Windows Presentation Foundation) |
| Target OS         | Windows 10/11 x64             |
| IDE               | Visual Studio 2022 or `dotnet CLI` |
| NuGet packages    | `Hardcodet.NotifyIcon.Wpf` (system tray), `H.NotifyIcon.Wpf` (alternative) |

To build from CLI:
```bash
dotnet build Pinnacle.sln -c Release
dotnet run --project Pinnacle/Pinnacle.csproj
```

---

## Step-by-Step Build Order

Follow this exact order to avoid dependency issues.

### Step 1 — Project Scaffold
1. Create a WPF App (.NET 8) project named `Pinnacle`.
2. Set `<UseWPF>true</UseWPF>` in the `.csproj`.
3. Set `<OutputType>WinExe</OutputType>` so no console window appears.
4. Add NuGet: `Hardcodet.NotifyIcon.Wpf`.
5. In `App.xaml.cs`, set `ShutdownMode = ShutdownMode.OnExplicitShutdown` so the app doesn't close when no window is visible.

### Step 2 — Models
- Implement `WindowInfo.cs`: `IntPtr Handle`, `string Title`, `string ProcessName`, `ImageSource Icon`, `bool IsPinned`.

### Step 3 — NativeMethods (P/Invoke)
Implement `NativeMethods.cs` with the following Win32 signatures:
- `EnumWindows` + `EnumWindowsProc`
- `GetWindowText` / `GetWindowTextLength`
- `IsWindowVisible`
- `GetWindowThreadProcessId`
- `SetWindowPos` with `HWND_TOPMOST` / `HWND_NOTOPMOST`
- `RegisterHotKey` / `UnregisterHotKey`
- `DwmRegisterThumbnail` / `DwmUpdateThumbnailProperties` / `DwmUnregisterThumbnail`
- `GetWindowLong` / `SetWindowLong` for `WS_EX_LAYERED` (opacity)
- `SetLayeredWindowAttributes`
- `SHGetFileInfo` for process icons (fallback)

### Step 4 — Services

#### HotkeyService
- On app start, call `RegisterHotKey(hwnd, id=1, MOD_WIN, VK_P)` for `Win+P`.
- Handle `WM_HOTKEY` in a WPF `HwndSource` message hook.
- When hotkey fires → open `WindowPickerView`.
- Implement `IDisposable`; unregister on dispose.

#### WindowEnumerationService
- `EnumWindows` callback: filter visible windows, skip taskbar/shell/own process.
- Filter criteria: `IsWindowVisible == true`, `GetWindowText length > 0`, exclude `Program Manager`.
- Return `List<WindowInfo>` sorted by Z-order (foreground window first).
- Extract icon via `Process.GetProcessById(...).MainModule.FileName` → `Icon.ExtractAssociatedIcon`.

#### WindowPinService
- `Pin(IntPtr hwnd)`: call `SetWindowPos(hwnd, HWND_TOPMOST, ...)` with `SWP_NOMOVE | SWP_NOSIZE`.
- `Unpin(IntPtr hwnd)`: call `SetWindowPos(hwnd, HWND_NOTOPMOST, ...)`.
- Keep a `HashSet<IntPtr>` of currently pinned windows.
- On pin: also apply transparency if opacity < 100%.

#### ThumbnailService (for window picker previews)
- Use `DwmRegisterThumbnail` to render a live thumbnail of each window into a `HwndHost` or a dedicated preview panel.

### Step 5 — System Tray (MainWindow)

- `MainWindow` is invisible (`Visibility = Hidden`, `ShowInTaskbar = false`).
- Use `TaskbarIcon` from `Hardcodet.NotifyIcon.Wpf` in `MainWindow.xaml`.
- Tray icon context menu items:
  - **Pin a Window** → opens `WindowPickerView`
  - **Unpin All**
  - **Settings** (opacity default, hotkey display)
  - **Exit**
- Update tray icon to `icon_pinned.ico` when ≥1 window is pinned.

### Step 6 — WindowPickerView

A **popup window** (not a dialog) that:
- Lists all open windows with icon + title + process name.
- Shows a live DWM thumbnail preview on hover.
- Has a search/filter text box at the top.
- On selecting a window → calls `WindowPinService.Pin(hwnd)` → closes picker → shows a brief toast.
- Keyboard support: arrow keys to navigate, Enter to pin, Esc to dismiss.
- Style: dark frosted-glass aesthetic (see DESIGN.md).

### Step 7 — PiP Overlay Controls

When a window is pinned, show a **thin translucent control bar** anchored to the top edge of the pinned window:
- **Unpin button** (📌 → 📍 toggle)
- **Opacity slider** (20%–100%)
- **Close/minimize passthrough buttons**
- The bar auto-hides after 2s of no mouse activity; reappears on hover.
- The bar itself is also `HWND_TOPMOST` and follows the pinned window on move.

To track window movement: use a `DispatcherTimer` at 60ms intervals to re-read `GetWindowRect` and reposition the overlay bar.

### Step 8 — Opacity Control
- Use `SetWindowLong` to add `WS_EX_LAYERED` to the pinned window's extended style.
- Use `SetLayeredWindowAttributes(hwnd, 0, alpha, LWA_ALPHA)` where `alpha` = 0–255.
- On unpin, restore `WS_EX_LAYERED` to its original state.

---

## Key Behaviours & Edge Cases

| Scenario | Expected Behaviour |
|---|---|
| Pinned window is closed by user | Detect via `IsWindow(hwnd) == false` in timer; clean up state, update tray |
| Pinned window goes fullscreen | Temporarily suppress topmost (fullscreen apps override it); restore on exit |
| Multiple windows pinned | All stay on top; each has its own overlay bar |
| App crashes / force-quit | Windows revert to normal on process exit (OS cleans SetWindowPos state) |
| UWP / Store apps | `SetWindowPos` works on UWP HWNDs; DWM thumbnail also works |
| Win+P conflicts with Windows Snap | Use a different modifier combo if conflict detected; offer remapping in Settings |

---

## What NOT To Do

- Do **not** create a visible main window. The app lives entirely in the system tray.
- Do **not** use `Thread.Sleep` for the overlay position tracker — use `DispatcherTimer`.
- Do **not** pin the Pinnacle app's own windows.
- Do **not** attempt to hook into the window's rendering pipeline — use `SetWindowPos` only.
- Do **not** ship with hardcoded hotkeys — make them configurable in Settings.

---

## Testing Checklist

- [ ] App launches to tray with no visible window
- [ ] Win+P opens WindowPickerView
- [ ] Tray right-click shows context menu
- [ ] Window list populates with icons and titles
- [ ] Search filters the list in real time
- [ ] Selecting a window pins it (stays on top when clicked away)
- [ ] Overlay bar appears and auto-hides
- [ ] Opacity slider changes window transparency live
- [ ] Unpin restores original window state
- [ ] Closing a pinned window cleans up tray icon state
- [ ] App exits cleanly via tray → Exit

---

## Deliverable

A single `.exe` (self-contained, `dotnet publish -r win-x64 --self-contained`) that requires no installation, runs from any folder, and persists in the system tray.

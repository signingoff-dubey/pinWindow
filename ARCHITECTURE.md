# ARCHITECTURE.md — Pinnacle
### Technical Architecture · v1.0

---

## 1. Technology Stack

| Layer | Technology | Reason |
|-------|-----------|--------|
| Language | C# 11 | Native Win32 P/Invoke, strong typing, async/await |
| Runtime | .NET 8 (Windows) | Long-term support, small self-contained publish size |
| UI Framework | WPF (Windows Presentation Foundation) | Native Windows rendering, XAML styling, HWND access |
| Win32 Interop | P/Invoke (`user32.dll`, `dwmapi.dll`) | Required for `SetWindowPos`, hotkeys, thumbnails |
| Tray | `Hardcodet.NotifyIcon.Wpf` (NuGet) | Mature WPF tray icon library |
| Config | `System.Text.Json` | Built-in, lightweight JSON serialization |
| MVVM | Manual (no framework) | App is small; Prism/MVVM Light would be overkill |

---

## 2. High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Pinnacle Process                          │
│                                                                  │
│  ┌──────────────┐    ┌──────────────────┐    ┌───────────────┐  │
│  │  HotkeyService│    │WindowEnumeration │    │ ConfigService │  │
│  │  (Win32 hook) │    │    Service       │    │ (JSON file)   │  │
│  └──────┬───────┘    └────────┬─────────┘    └───────┬───────┘  │
│         │                     │                       │          │
│         ▼                     ▼                       │          │
│  ┌──────────────────────────────────────┐             │          │
│  │           Application Shell          │◄────────────┘          │
│  │  (App.xaml.cs + MainWindow [hidden]) │                        │
│  │  - System Tray (TaskbarIcon)         │                        │
│  │  - Message pump (HwndSource)         │                        │
│  └──────────────┬───────────────────────┘                        │
│                 │                                                 │
│        ┌────────┴──────────┐                                     │
│        ▼                   ▼                                     │
│  ┌───────────────┐  ┌──────────────────────────────────────────┐ │
│  │ WindowPicker  │  │         WindowPinService                  │ │
│  │    View       │  │  - Pin(hwnd)  → SetWindowPos TOPMOST      │ │
│  │  (popup UI)   │  │  - Unpin(hwnd)→ SetWindowPos NOTOPMOST    │ │
│  └───────────────┘  │  - HashSet<IntPtr> _pinned               │ │
│                     │  - Dict<IntPtr, OverlayBar> _overlays     │ │
│                     └──────────────────┬─────────────────────── ┘ │
│                                        │                          │
│                                        ▼                          │
│                          ┌─────────────────────────┐             │
│                          │    PinnedOverlayView     │             │
│                          │  (one per pinned window) │             │
│                          │  - Opacity slider        │             │
│                          │  - Unpin button          │             │
│                          │  - Position tracker      │             │
│                          └─────────────────────────┘             │
└─────────────────────────────────────────────────────────────────┘
```

---

## 3. Win32 API Usage

### 3.1 Always-on-Top: `SetWindowPos`

```csharp
// Pin
SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE);

// Unpin
SetWindowPos(hwnd, HWND_NOTOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE);
```

`HWND_TOPMOST = new IntPtr(-1)`
`HWND_NOTOPMOST = new IntPtr(-2)`

### 3.2 Global Hotkey Registration

```csharp
// In a WPF window's constructor, get the HWND:
var hwndSource = HwndSource.FromHwnd(new WindowInteropHelper(this).Handle);
hwndSource.AddHook(WndProc);

// Register Win+P (MOD_WIN=0x0008, VK_P=0x50)
RegisterHotKey(hwnd, hotkey_id=1, MOD_WIN, 0x50);

// Handle in WndProc:
const int WM_HOTKEY = 0x0312;
if (msg == WM_HOTKEY && wParam.ToInt32() == hotkey_id) {
    OpenWindowPicker();
}
```

### 3.3 Window Enumeration

```csharp
EnumWindows((hwnd, lParam) => {
    if (!IsWindowVisible(hwnd)) return true;
    var len = GetWindowTextLength(hwnd);
    if (len == 0) return true;
    // Get title, process name, icon → build WindowInfo
    return true; // continue enumeration
}, IntPtr.Zero);
```

### 3.4 Opacity via Layered Windows

```csharp
// Add WS_EX_LAYERED to the window's extended style
int exStyle = GetWindowLong(hwnd, GWL_EXSTYLE);
SetWindowLong(hwnd, GWL_EXSTYLE, exStyle | WS_EX_LAYERED);

// Set alpha (0=transparent, 255=opaque)
byte alpha = (byte)(opacity * 255 / 100);
SetLayeredWindowAttributes(hwnd, 0, alpha, LWA_ALPHA);

// On unpin: restore original exStyle
SetWindowLong(hwnd, GWL_EXSTYLE, originalExStyle);
```

### 3.5 DWM Thumbnail (Window Picker Preview)

```csharp
DwmRegisterThumbnail(destinationHwnd, sourceHwnd, out IntPtr thumb);
DWM_THUMBNAIL_PROPERTIES props = new() {
    dwFlags = DWM_TNP_VISIBLE | DWM_TNP_RECTDESTINATION | DWM_TNP_OPACITY,
    fVisible = true,
    rcDestination = new RECT { ... }, // preview rect in picker popup
    opacity = 255
};
DwmUpdateThumbnailProperties(thumb, ref props);
// On picker close:
DwmUnregisterThumbnail(thumb);
```

---

## 4. Component Details

### 4.1 `NativeMethods.cs`

All P/Invoke declarations live here. Follow this pattern:

```csharp
internal static class NativeMethods {
    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    internal static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter,
        int x, int y, int cx, int cy, uint uFlags);

    [DllImport("user32.dll")]
    internal static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);

    // ... all other signatures
}
```

Constants (`HWND_TOPMOST`, `SWP_NOMOVE`, `GWL_EXSTYLE`, etc.) go in a separate `NativeConstants.cs`.

### 4.2 `WindowEnumerationService.cs`

```csharp
public class WindowEnumerationService {
    public List<WindowInfo> GetVisibleWindows() { ... }
    private bool ShouldInclude(IntPtr hwnd) { ... } // filter shell/taskbar/own process
    private ImageSource? ExtractIcon(IntPtr hwnd) { ... }
}
```

Exclusion list for `ShouldInclude`:
- Window class name is `Shell_TrayWnd`, `Progman`, `WorkerW`
- Process is `Pinnacle` itself
- `IsWindowVisible` returns false
- Title is empty

### 4.3 `WindowPinService.cs`

```csharp
public class WindowPinService {
    private readonly Dictionary<IntPtr, PinnedWindowState> _pinned = new();

    public void Pin(IntPtr hwnd) {
        // Save original exStyle
        // Apply TOPMOST + opacity
        // Create and show PinnedOverlayView
        // Add to _pinned
    }

    public void Unpin(IntPtr hwnd) {
        // Restore exStyle
        // SetWindowPos NOTOPMOST
        // Close overlay
        // Remove from _pinned
    }

    public void UnpinAll() => _pinned.Keys.ToList().ForEach(Unpin);
    public bool IsPinned(IntPtr hwnd) => _pinned.ContainsKey(hwnd);
}

record PinnedWindowState(int OriginalExStyle, PinnedOverlayView Overlay);
```

### 4.4 `HotkeyService.cs`

```csharp
public class HotkeyService : IDisposable {
    private HwndSource _source;
    private int _currentId = 1;
    public event Action? HotkeyTriggered;

    public void Register(IntPtr ownerHwnd, uint modifiers, uint key) { ... }
    public void Unregister() { ... }
    private IntPtr WndProc(IntPtr hwnd, int msg, IntPtr wParam, IntPtr lParam, ref bool handled) { ... }
    public void Dispose() => Unregister();
}
```

### 4.5 `PinnedOverlayView`

This WPF window is:
- `AllowsTransparency="True"` with `WindowStyle="None"`
- `Topmost="True"`
- Height ≈ 36px, Width = pinned window width
- Background: semi-transparent dark bar
- Contains: pin icon (📌), opacity slider (`Slider`), unpin button

Position tracking:

```csharp
_timer = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(60) };
_timer.Tick += (_, _) => {
    if (!NativeMethods.GetWindowRect(_targetHwnd, out RECT r)) {
        // window closed → unpin
        return;
    }
    Left = r.Left;
    Top = r.Top - Height; // bar sits just above window, or overlay at top edge
};
_timer.Start();
```

Auto-hide:

```csharp
// On MouseLeave from the overlay AND from target window area:
_hideTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(2) };
_hideTimer.Tick += (_, _) => { Opacity = 0; _hideTimer.Stop(); };
// On MouseEnter:
_hideTimer.Stop();
Opacity = 1;
```

---

## 5. Data Flow: Pin a Window

```
User presses Win+P
    │
    ▼
HotkeyService.WndProc → fires HotkeyTriggered event
    │
    ▼
App.xaml.cs handler → new WindowPickerView().Show()
    │
    ▼
WindowPickerView opens → calls WindowEnumerationService.GetVisibleWindows()
    │
    ▼
User selects a WindowInfo entry
    │
    ▼
WindowPickerView calls WindowPinService.Pin(windowInfo.Handle)
    │
    ├──► SetWindowPos(hwnd, HWND_TOPMOST, ...)
    ├──► SetLayeredWindowAttributes(hwnd, alpha=230)
    └──► new PinnedOverlayView(hwnd).Show()
              │
              └──► DispatcherTimer starts tracking hwnd position
```

---

## 6. Config File

Stored at: `%APPDATA%\Pinnacle\settings.json`

```json
{
  "hotkey": {
    "modifiers": 8,
    "key": 80
  },
  "defaultOpacity": 90,
  "overlayAutoHideSeconds": 2,
  "launchAtStartup": false
}
```

Load on startup via `ConfigService.Load()`. Save on any change.

---

## 7. Startup & Shutdown

### Startup
1. `App.xaml.cs` → `OnStartup`:
   - Load `ConfigService`
   - Create invisible `MainWindow`
   - Initialize `TaskbarIcon`
   - Register global hotkey
   - Register `SessionEnding` handler for clean shutdown

### Shutdown
1. `UnregisterHotKey` for all hotkeys
2. `WindowPinService.UnpinAll()` (restore all windows)
3. Dispose `TaskbarIcon`
4. `Application.Current.Shutdown()`

---

## 8. Error Handling

| Scenario | Handling |
|----------|----------|
| `RegisterHotKey` fails (conflict) | Show balloon tooltip: "Win+P is taken. Go to Settings to remap." |
| `SetWindowPos` returns false | Log to debug; show toast "Could not pin this window." |
| Pinned window HWND becomes invalid | `GetWindowRect` fails → auto-unpin, clean up state |
| Icon extraction fails | Use a generic app icon fallback |
| Config file corrupt | Delete and recreate with defaults |

---

## 9. Publishing

```bash
dotnet publish Pinnacle/Pinnacle.csproj \
  -c Release \
  -r win-x64 \
  --self-contained true \
  -p:PublishSingleFile=true \
  -p:IncludeNativeLibrariesForSelfExtract=true \
  -o ./publish
```

Output: `publish/Pinnacle.exe` — single file, ~15–25MB, no install required.

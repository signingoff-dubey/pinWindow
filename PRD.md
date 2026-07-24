# PRD.md — Pinnacle
### Product Requirements Document · v1.0

---

## 1. Problem Statement

Windows does not offer a native, universal "always on top" mechanism accessible to end users. Picture-in-Picture (PiP) exists only in apps that explicitly implement it (browsers, some media players). If a user wants to watch Prime Video while working in another app, or keep a terminal visible while reading docs, they have no built-in way to do it.

**Pinnacle solves this**: pin any running window to the top of the screen stack, resize it like a PiP panel, control its opacity, and keep it there — regardless of what else the user does.

---

## 2. Target User

- Students and developers who multitask heavily (e.g. watching a tutorial while coding)
- Power users who want reference material (PDFs, chats, dashboards) always visible
- Anyone who uses a single monitor and wants a lightweight pseudo-multi-tasking experience

---

## 3. Goals

| Goal | Description |
|------|-------------|
| **G1** | Pin any visible Windows application to always-on-top with two interactions or fewer |
| **G2** | Offer PiP-style controls: resize, opacity, unpin |
| **G3** | Zero friction — no installation wizard, no visible main window, lives in system tray |
| **G4** | Support multiple simultaneously pinned windows |
| **G5** | Hotkey-first UX for keyboard-native users |

---

## 4. Non-Goals (v1.0)

- No screen recording or capture
- No audio routing or mixing
- No macOS / Linux support
- No cloud sync of settings
- No window layout profiles (snap-to-corner presets are a v2 feature)

---

## 5. Features

### F1 — System Tray Residence
- The app runs as a tray icon (notification area).
- No main application window is ever shown.
- Tray icon changes appearance when ≥1 window is pinned.
- Right-click tray icon to access all core actions.

### F2 — Global Hotkey: Win+P
- Pressing `Win+P` from any context opens the **Window Picker**.
- Hotkey is configurable via Settings.
- If `Win+P` conflicts with system shortcuts, user is warned on first launch and prompted to remap.

### F3 — Window Picker
- A popup panel listing all currently open, visible windows.
- Each entry shows: app icon, window title, process name.
- Live DWM thumbnail preview on hover.
- Real-time search/filter by title or process name.
- Keyboard-navigable (↑↓ arrows, Enter to pin, Esc to close).
- Clicking a window entry pins it immediately.

### F4 — PiP-Style Pinning
- Pinned window is set to `HWND_TOPMOST` via `SetWindowPos`.
- Window remains fully interactive — user can click inside it normally.
- Window can be freely resized and moved by the user (no constraints imposed).
- Pinnacle does not capture or redirect the window's input.

### F5 — Overlay Control Bar
- A thin translucent bar anchored to the top edge of the pinned window.
- Contains: Unpin button, Opacity slider, a visual "pinned" badge.
- Auto-hides 2 seconds after mouse leaves the bar or the pinned window.
- Re-appears when mouse hovers near the top edge of the pinned window.
- The bar tracks window position in real time (60ms poll via `DispatcherTimer`).
- The bar is also always-on-top and cannot be accidentally clicked through.

### F6 — Opacity Control
- Slider in the overlay bar: range 20%–100%.
- Default: 90% (barely noticeable dimming to indicate pinned state).
- Changes apply in real time via `SetLayeredWindowAttributes`.
- Opacity is per-window (each pinned window has independent opacity).

### F7 — Unpin
- Unpin button in overlay bar.
- "Unpin All" in tray context menu.
- On unpin: restore `HWND_NOTOPMOST`, restore original opacity/layered state.

### F8 — Multi-Window Support
- Any number of windows can be pinned simultaneously.
- Each has its own overlay bar.
- Tray shows count badge when multiple windows are pinned.

### F9 — Settings
- Accessible via tray menu → Settings.
- Options:
  - Hotkey remapping (display current, click to re-record)
  - Default opacity for newly pinned windows
  - Launch at Windows startup (registry `Run` key toggle)
  - Overlay bar auto-hide delay (1s / 2s / 5s / never)

### F10 — Autostart
- Optional startup entry in `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`.
- Toggled in Settings. Off by default.

---

## 6. User Flows

### Primary Flow: Pin via Hotkey
```
User presses Win+P
  → Window Picker opens (centered on screen)
  → User types to filter OR uses arrow keys
  → User presses Enter (or clicks)
  → Window is pinned, Picker closes
  → Brief toast: "Pinned: [Window Title]"
  → Overlay bar appears on pinned window
```

### Secondary Flow: Pin via Tray
```
User right-clicks tray icon
  → Clicks "Pin a Window..."
  → Window Picker opens
  → (same as above)
```

### Unpin Flow
```
User hovers over pinned window
  → Overlay bar fades in
  → User clicks Unpin (📍) button
  → Window reverts to normal state
  → Overlay bar disappears
  → Toast: "Unpinned: [Window Title]"
```

---

## 7. Acceptance Criteria

| ID | Criterion |
|----|-----------|
| AC1 | App launches with no visible window; only tray icon appears |
| AC2 | Win+P triggers Window Picker from any foreground app |
| AC3 | Window Picker lists all visible non-system windows with icons |
| AC4 | Pinning a window causes it to remain on top when other windows are focused |
| AC5 | Overlay bar auto-hides and reappears on hover |
| AC6 | Opacity slider changes pinned window opacity live |
| AC7 | Unpin restores the window to its exact prior state |
| AC8 | Closing a pinned window is handled gracefully (no crash, tray updates) |
| AC9 | Multiple windows can be pinned simultaneously with independent controls |
| AC10 | Settings persist across app restarts (JSON config file) |
| AC11 | App ships as a single self-contained `.exe` with no installer required |

---

## 8. Out of Scope for v1.0

- Snap-to-corner / preset positions
- Custom hotkeys per window
- Window size presets (e.g., "PiP Small / Medium / Large")
- Integration with virtual desktops
- Remote/network window support

---

## 9. Success Metrics (Post-launch)

- User can pin their first window within 30 seconds of first launch
- Zero crashes when pinned window is closed externally
- App memory footprint < 50MB at idle

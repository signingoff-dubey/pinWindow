# DESIGN.md — Pinnacle
### UI / UX Design Specification · v1.0

---

## 1. Design Philosophy

Pinnacle is a power tool, not a consumer app. Its UI should feel like it was designed by a developer who cares about aesthetics — **sharp, dark, surgical**. No rounded-corner card stacks. No gradients that look like a SaaS landing page. The aesthetic is **industrial glass**: deep dark backgrounds, crisp geometry, a single accent color that means "pinned / active."

Every interaction should feel immediate. No loading spinners. No animations longer than 200ms. The overlay bar should feel like it's *part of the OS*, not stuck on top of it.

---

## 2. Color Palette

```
Background (deepest):   #0D0D0F
Background (surface):   #141416
Background (elevated):  #1C1C20
Border / separator:     #2A2A30
Text primary:           #E8E8EC
Text secondary:         #888892
Accent (pinned):        #4F8EF7   ← electric blue — the "pinned" signal color
Accent hover:           #6BA3FF
Danger (unpin):         #E05555
Overlay bar bg:         rgba(14, 14, 18, 0.88)  ← frosted dark
```

---

## 3. Typography

```
Display / labels:    "DM Mono" (Google Fonts) — monospaced, sharp, utilitarian
UI labels / body:    "Inter" at weight 400/500  (fallback to Segoe UI)
Icon font:           Segoe Fluent Icons (built into Windows 11) or SVG icons
```

Use `DM Mono` for the window title display in the picker — it gives a "process name" terminal feel.
Use `Inter` for button labels and settings text.

---

## 4. Window Picker UI

### Layout

```
┌────────────────────────────────────────────────┐
│  🔍  Search windows...                  [Esc]  │  ← search bar, full width
├────────────────────────────────────────────────┤
│                                                │
│  [icon] Window Title              ProcessName  │  ← row, 52px tall
│         ──────────────────────────────────── ← DWM preview panel (right side, 220x140)
│  [icon] Window Title              ProcessName  │
│                                                │
│  [icon] Window Title ← selected →             │
│                                                │
│  [icon] Window Title              ProcessName  │
│                                                │
└────────────────────────────────────────────────┘
```

The picker is a **two-column layout**:
- Left column (flex): scrollable window list (min-width 340px)
- Right panel (fixed 220px): DWM live thumbnail of the hovered window

### Dimensions
- Window: 600 × 420px
- Position: centered on the primary monitor
- Window style: `WindowStyle=None`, `AllowsTransparency=True`
- Background: `#141416` with a 1px `#2A2A30` border
- Corner radius: 8px (WPF `Border` with `CornerRadius="8"`)

### Search Bar
- Height: 48px
- Font: Inter 14px, color `#E8E8EC`
- Placeholder: "Search windows..." in `#444450`
- Left icon: magnifier SVG, `#888892`
- Right text: "Esc to dismiss" in `#444450`, 11px
- Bottom border only: 1px `#2A2A30`
- Focus state: accent bottom border `#4F8EF7`

### Window List Row (52px)
- Left: 20px padding
- App icon: 20×20, rounded 4px
- Gap: 10px
- Title: Inter 13px `#E8E8EC`, truncated with ellipsis
- Process name: DM Mono 11px `#888892`, right-aligned, 16px right padding
- Hover state: background `#1C1C20`
- Selected/active state: left accent bar `3px #4F8EF7`, background `#1E2030`
- Transition: `background` 80ms ease

### DWM Thumbnail Panel (right)
- Background: `#0D0D0F`
- Title: DM Mono 10px `#888892`, top padding 8px, centered
- Thumbnail: fills remaining space with letterboxing
- Border: 1px `#2A2A30` on left side only (separator)
- "No preview" state: centered lock icon in `#2A2A30`

### Animation
- Picker entrance: `ScaleTransform` from 0.96 → 1.0 + `Opacity` 0 → 1, duration 120ms ease-out
- Row hover: instant background change (no delay)

---

## 5. Overlay Control Bar

This is the most visible Pinnacle UI element — it lives permanently on top of the pinned window.

### Layout

```
┌──────────────────────────────────────────────────┐
│ 📌  Prime Video — Firefox    ░░░░░░░░░░░  85%  ✕ │
│     [  ←──────────── opacity slider ──────────→]  │
└──────────────────────────────────────────────────┘
```

- Height: 36px
- Width: matches pinned window width exactly
- Position: top edge of the pinned window (overlaid, not above)
- Background: `rgba(13, 13, 15, 0.88)` — near-opaque dark glass
- Backdrop blur: if WPF supports it via `WindowChrome` trick, apply; otherwise solid dark

### Contents (left → right)
- 📌 Pin icon (16px, `#4F8EF7`) — click to unpin
- Window title, truncated (Inter 12px, `#E8E8EC`)
- Separator dot (·, `#2A2A30`)
- Opacity percentage (DM Mono 11px, `#888892`)
- Opacity slider (`Slider`, custom styled, 120px wide)
- Close button [×] (16px, hover: `#E05555`)

### Slider Style (WPF `Slider`)
- Track height: 2px, color `#2A2A30`
- Fill color (left of thumb): `#4F8EF7`
- Thumb: circle 10px, `#4F8EF7`, hover → `#6BA3FF`
- No tick marks

### Auto-hide
- On mouse leave (bar + window area): `Opacity` animates 1 → 0 over 300ms after a 2s delay
- On mouse enter: `Opacity` animates 0 → 1 over 120ms immediately
- When hidden (`Opacity=0`): `IsHitTestVisible=False` so clicks pass through

### Pinned Badge
- When the bar is hidden, a small 8×8px `#4F8EF7` dot appears at the top-left corner of the pinned window (WPF overlay window, 8×8px, `Topmost=True`).
- This dot is the only visual indicator that a window is pinned when the bar is hidden.

---

## 6. System Tray

- **Default icon**: outlined pin icon, white/grey on transparent background
- **Active icon** (≥1 pinned): filled pin icon with `#4F8EF7` accent dot at bottom-right
- **Tooltip**: "Pinnacle · 2 windows pinned" (or "Pinnacle · Idle")

### Context Menu

```
  📌 Pin a Window...        Ctrl+Win+P
  ────────────────────────────────────
  ○ Prime Video (pinned)     [Unpin]
  ○ Terminal (pinned)        [Unpin]
  ────────────────────────────────────
  ✕  Unpin All
  ────────────────────────────────────
  ⚙  Settings
  ────────────────────────────────────
  ⏻  Exit
```

- Style: use WPF custom `ContextMenu` with dark theme matching palette
- Pinned windows shown dynamically (one entry per pinned window)
- [Unpin] button inline on the right

---

## 7. Settings Window

A small, clean settings panel.

### Dimensions: 420 × 380px, centered, `WindowStyle=None`

### Layout

```
┌─────────────────────────────────┐
│  ⚙ Settings            [Close]  │
├─────────────────────────────────┤
│                                 │
│  HOTKEY                         │
│  [ Win + P  ▾ Click to remap ]  │
│                                 │
│  DEFAULT OPACITY                │
│  ●───────────────── 90%         │
│                                 │
│  OVERLAY AUTO-HIDE              │
│  [ 2 seconds         ▾ ]        │
│                                 │
│  LAUNCH AT STARTUP              │
│  [ ○ ──── ] Off                 │
│                                 │
│  ────────────────────────────── │
│  Pinnacle v1.0 · MIT License    │
└─────────────────────────────────┘
```

- Section labels: DM Mono 10px, `#888892`, uppercase, letter-spacing 0.08em
- Toggle switches: custom WPF toggle (pill shape, `#4F8EF7` when on, `#2A2A30` when off)
- Dropdowns: styled `ComboBox` matching dark palette

---

## 8. Toast Notifications

Brief feedback toasts in the bottom-right of the screen.

- Dimensions: 280 × 52px
- Background: `#1C1C20`, 1px `#2A2A30` border, `CornerRadius=6`
- Contents: small icon (📌 or ✓) + message text (Inter 13px)
- Animation: slide in from right (200ms) → hold 2s → slide out (200ms)
- Position: 20px from bottom-right of primary monitor
- `Topmost=True`, no taskbar entry, no focus steal

Examples:
- "📌 Pinned: Prime Video"
- "✓ Unpinned: Terminal"
- "⚠ Could not pin this window"

---

## 9. WPF Implementation Notes

### Transparent Windows
```xml
<Window AllowsTransparency="True"
        WindowStyle="None"
        Background="Transparent">
```

### Rounded Border
```xml
<Border Background="#141416"
        BorderBrush="#2A2A30"
        BorderThickness="1"
        CornerRadius="8">
```

### Custom Scrollbar
Override `ScrollBar` template to use a 4px wide, `#2A2A30` track with `#444450` thumb. No arrows.

### Acrylic / Blur (Windows 11)
For Windows 11, apply `DwmSetWindowAttribute` with `DWMWINDOWATTRIBUTE.DWMWA_SYSTEMBACKDROP_TYPE = DWMSBT_TABBEDWINDOW` for native Mica/Acrylic effect. Gracefully degrade to solid `#141416` on Windows 10.

---

## 10. Accessibility

- All interactive elements have `AutomationProperties.Name` set
- Keyboard navigation: Tab order on all controls
- Window Picker fully keyboard-navigable (↑↓ + Enter + Esc)
- Minimum touch target: 32×32px for all buttons
- High contrast mode: fall back to system colors when `SystemParameters.HighContrast` is true

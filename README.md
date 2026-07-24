# Pinnacle

> A Windows desktop utility that lets you pin any running application window to always stay on top. Picture-in-Picture for everything.

## Features

- 🖼️ **Universal PiP**: Pin any window — browser, video player, terminal, PDF — to stay on top
- 🎛️ **Opacity Control**: Adjust transparency from 20% to 100% per pinned window
- 🖱️ **Overlay Controls**: Auto-hiding control bar with unpin, opacity slider, and close
- ⌨️ **Global Hotkey**: `Win+P` opens the window picker instantly
- 🧷 **System Tray**: Lives in the notification area; no main window
- 🪟 **Multi-Window**: Pin multiple windows simultaneously

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Language | C# 11 |
| Runtime | .NET 8 |
| UI | WPF |
| Tray | Hardcodet.NotifyIcon.Wpf |
| Interop | Win32 P/Invoke |

## Build

```bash
dotnet build Pinnacle.sln -c Release
```

## Run

```bash
dotnet run --project Pinnacle/Pinnacle.csproj
```

## Publish

```bash
dotnet publish Pinnacle/Pinnacle.csproj \
  -c Release \
  -r win-x64 \
  --self-contained true \
  -p:PublishSingleFile=true \
  -p:IncludeNativeLibrariesForSelfExtract=true \
  -o ./publish
```

## License

MIT
